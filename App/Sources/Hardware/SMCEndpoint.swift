import Foundation
import IOKit

/// 直接与 AppleSMC 内核服务通信（仅 arm64 / Apple Silicon 使用）。
/// 结构体按 AppleSMCKeyData_t 的 80 字节布局手工读写，避免 Swift 结构体对齐差异。
final class SMCEndpoint {
    static let shared = SMCEndpoint()

    private var conn: io_connect_t = 0
    private var service: io_service_t = 0
    private let lock = NSLock()
    private(set) var isOpen = false
    private(set) var openError: String?

    private let kernelIndexSMC: UInt32 = 2
    private let cmdReadBytes: UInt8 = 5
    private let cmdWriteBytes: UInt8 = 6
    private let cmdReadIndex: UInt8 = 8
    private let cmdReadKeyInfo: UInt8 = 9

    private init() {
        service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { openError = "未找到 AppleSMC 服务"; return }
        let kr = IOServiceOpen(service, mach_task_self_, 0, &conn)
        if kr == KERN_SUCCESS {
            isOpen = true
        } else {
            openError = "打开 AppleSMC 失败 (0x\(String(kr, radix: 16)))"
        }
    }

    deinit {
        if conn != 0 { IOServiceClose(conn) }
        if service != 0 { IOObjectRelease(service) }
    }

    struct KeyMeta {
        let key: String
        let dataSize: Int
        let dataType: UInt32
        let attributes: UInt8
    }

    struct KeyValue {
        let key: String
        let dataType: UInt32
        let bytes: [UInt8]

        var typeString: String {
            let b: [UInt8] = [UInt8((dataType >> 24) & 0xff), UInt8((dataType >> 16) & 0xff),
                              UInt8((dataType >> 8) & 0xff), UInt8(dataType & 0xff)]
            return String(bytes: b, encoding: .ascii) ?? "????"
        }

        var floatValue: Float? {
            guard bytes.count == 4 else { return nil }
            return Float(bitPattern: UInt32(bytes[0]) | (UInt32(bytes[1]) << 8) |
                         (UInt32(bytes[2]) << 16) | (UInt32(bytes[3]) << 24))
        }

        var uintValue: UInt32? {
            guard bytes.count >= 4 else { return nil }
            return (UInt32(bytes[0]) << 24) | (UInt32(bytes[1]) << 16) |
                   (UInt32(bytes[2]) << 8) | UInt32(bytes[3])
        }
    }

    // MARK: - 底层调用

    private func fourCC(_ key: String) -> UInt32 {
        var r: UInt32 = 0
        for b in key.utf8.prefix(4) { r = (r << 8) | UInt32(b) }
        return r
    }

    private func stringFrom(key: UInt32) -> String {
        let b: [UInt8] = [UInt8((key >> 24) & 0xff), UInt8((key >> 16) & 0xff),
                          UInt8((key >> 8) & 0xff), UInt8(key & 0xff)]
        return String(bytes: b, encoding: .ascii) ?? "????"
    }

    private func putU32(_ buf: inout [UInt8], _ offset: Int, _ value: UInt32) {
        buf[offset] = UInt8(value & 0xff)
        buf[offset + 1] = UInt8((value >> 8) & 0xff)
        buf[offset + 2] = UInt8((value >> 16) & 0xff)
        buf[offset + 3] = UInt8((value >> 24) & 0xff)
    }

    private func getU32(_ buf: [UInt8], _ offset: Int) -> UInt32 {
        UInt32(buf[offset]) | (UInt32(buf[offset + 1]) << 8) |
        (UInt32(buf[offset + 2]) << 16) | (UInt32(buf[offset + 3]) << 24)
    }

    private func call(_ input: inout [UInt8]) -> [UInt8]? {
        var output = [UInt8](repeating: 0, count: 80)
        var outSize = 80
        let kr = input.withUnsafeMutableBytes { inPtr in
            output.withUnsafeMutableBytes { outPtr in
                IOConnectCallStructMethod(conn, kernelIndexSMC, inPtr.baseAddress, 80, outPtr.baseAddress, &outSize)
            }
        }
        guard kr == KERN_SUCCESS else { return nil }
        return output
    }

    // MARK: - 公开接口

    func meta(for key: String) -> KeyMeta? {
        guard isOpen else { return nil }
        lock.lock(); defer { lock.unlock() }
        var input = [UInt8](repeating: 0, count: 80)
        putU32(&input, 0, fourCC(key))
        input[42] = cmdReadKeyInfo
        guard let output = call(&input), output[40] == 0 else { return nil }
        return KeyMeta(key: key, dataSize: Int(getU32(output, 28)), dataType: getU32(output, 32), attributes: output[36])
    }

    func read(_ key: String, meta: KeyMeta? = nil) -> KeyValue? {
        guard isOpen else { return nil }
        guard let m = meta ?? self.meta(for: key), m.dataSize > 0, m.dataSize <= 32 else { return nil }
        lock.lock(); defer { lock.unlock() }
        var input = [UInt8](repeating: 0, count: 80)
        putU32(&input, 0, fourCC(key))
        putU32(&input, 28, UInt32(m.dataSize))
        input[42] = cmdReadBytes
        guard let output = call(&input), output[40] == 0 else { return nil }
        let bytes = Array(output[48..<(48 + m.dataSize)])
        return KeyValue(key: key, dataType: m.dataType, bytes: bytes)
    }

    func readFloat(_ key: String, meta: KeyMeta? = nil) -> Float? {
        guard let m = meta ?? self.meta(for: key), m.dataType == 0x666c7420 || m.dataSize == 4 else { return nil }
        return read(key, meta: m)?.floatValue
    }

    /// 需要 root 权限；用于风扇目标转速写入。
    func writeFloat(_ key: String, value: Float) -> Bool {
        guard isOpen, let m = meta(for: key), m.dataSize == 4 else { return false }
        lock.lock(); defer { lock.unlock() }
        var input = [UInt8](repeating: 0, count: 80)
        putU32(&input, 0, fourCC(key))
        putU32(&input, 28, UInt32(m.dataSize))
        putU32(&input, 32, m.dataType)
        input[36] = m.attributes
        input[42] = cmdWriteBytes
        var v = value.bitPattern
        withUnsafeBytes(of: &v) { raw in
            for (i, b) in raw.enumerated() { input[48 + i] = b }
        }
        guard let output = call(&input) else { return false }
        return output[40] == 0
    }

    /// 枚举全部 SMC 键名。
    func allKeys() -> [String] {
        guard isOpen else { return [] }
        guard let keyCount = read("#KEY")?.uintValue else { return [] }
        var keys: [String] = []
        keys.reserveCapacity(Int(keyCount))
        for i in 0..<keyCount {
            lock.lock()
            var input = [UInt8](repeating: 0, count: 80)
            input[42] = cmdReadIndex
            putU32(&input, 44, i)
            let output = call(&input)
            lock.unlock()
            guard let out = output, out[40] == 0 else { continue }
            keys.append(stringFrom(key: getU32(out, 0)))
        }
        return keys
    }

    /// 读取全部浮点型传感器，用于诊断与温度簇归类。
    func allFloatSensors() -> [(key: String, value: Float)] {
        var result: [(String, Float)] = []
        for key in allKeys() where key.hasPrefix("T") || key.hasPrefix("F") || key.hasPrefix("f") || key.hasPrefix("V") {
            guard let m = meta(for: key), m.dataType == 0x666c7420, m.dataSize == 4 else { continue }
            if let v = read(key, meta: m)?.floatValue { result.append((key, v)) }
        }
        return result
    }
}
