import Foundation
import Combine
import DiskArbitration

enum DiskHealthLevel: String {
    case good, caution, risk, unknown

    var label: String {
        switch self {
        case .good: return "良好"
        case .caution: return "需关注"
        case .risk: return "风险"
        case .unknown: return "不可用"
        }
    }
}

struct DiskHealthInfo: Identifiable, Hashable {
    let id: String
    let device: String
    let model: String
    let capacityBytes: UInt64
    let busProtocol: String
    let isInternal: Bool
    let isSolidState: Bool
    let firmware: String?
    let serialMasked: String?
    let smartAvailable: Bool
    let smartPassed: Bool?
    let smartStatusRaw: String
    let criticalWarning: Int?
    let temperature: Int?
    let percentageUsed: Int?
    let availableSpare: Int?
    let availableSpareThreshold: Int?
    let dataUnitsReadBytes: UInt64?
    let dataUnitsWrittenBytes: UInt64?
    let hostReads: UInt64?
    let hostWrites: UInt64?
    let powerOnHours: Int?
    let powerCycles: Int?
    let unsafeShutdowns: Int?
    let mediaErrors: Int?
    let errorLogEntries: Int?
    let controllerBusyMinutes: Int?
    let reallocatedSectors: Int?
    let note: String
    let dataSource: String
    let updatedAt: Date

    var level: DiskHealthLevel {
        if let passed = smartPassed {
            if !passed { return .risk }
            if let warning = criticalWarning, warning != 0 { return .risk }
            if let errors = mediaErrors, errors > 0 { return .risk }
            if let used = percentageUsed, used >= 95 { return .risk }
            if let spare = availableSpare, let threshold = availableSpareThreshold,
               threshold > 0, spare < threshold { return .risk }
            if let used = percentageUsed, used >= 80 { return .caution }
            if let temp = temperature, temp >= 70 { return .caution }
            if let errors = reallocatedSectors, errors > 0 { return .caution }
            return .good
        }
        return .unknown
    }

    var remainingLifePercent: Int? {
        guard let used = percentageUsed else { return nil }
        return max(0, 100 - min(100, used))
    }

    var locationLabel: String { isInternal ? "内置磁盘" : "外接磁盘" }

    var kindLabel: String {
        if busProtocol == "Apple Fabric" { return "Apple Fabric · 内置 NVMe" }
        if busProtocol.uppercased().contains("USB") { return "USB 外接" }
        return busProtocol
    }

    /// 概览页存储卡片使用的简短健康摘要。
    var briefHealth: String {
        if smartAvailable, let passed = smartPassed {
            if !passed { return "SMART 异常" }
            var parts = ["SMART 良好"]
            if let temp = temperature { parts.append("\(temp)°C") }
            return parts.joined(separator: " · ")
        }
        if let passed = smartPassed, passed {
            return smartStatusRaw == "Verified" ? "SMART 已验证" : "SMART 良好"
        }
        if smartPassed == false { return "SMART 异常" }
        return "SMART 不可用"
    }
}

enum DiskHealthReader {
    /// 查找 smartctl（smartmontools），兼容 Homebrew（Apple Silicon / Intel）与常见路径。
    static func smartctlPath() -> String? {
        var candidates: [String] = []
        if let env = ProcessInfo.processInfo.environment["SMARTCTL_PATH"], !env.isEmpty {
            candidates.append(env)
        }
        candidates += [
            "/opt/homebrew/bin/smartctl",
            "/usr/local/bin/smartctl",
            "/opt/homebrew/sbin/smartctl",
            "/usr/local/sbin/smartctl",
            "/usr/bin/smartctl"
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return path
        }
        return nil
    }

    private static func plist(_ path: String, _ args: [String]) -> [String: Any]? {
        let result = Shell.run(path, args, timeout: 6)
        guard let data = result.stdout.data(using: .utf8), !data.isEmpty,
              let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = object as? [String: Any] else { return nil }
        return dict
    }

    private static let daSession: DASession? = DASessionCreate(kCFAllocatorDefault)

    /// 通过 DiskArbitration 读取磁盘元数据：只获取设备描述，不探测卷内文件，
    /// 不会触发「访问可移除宗卷」权限弹窗，也不会因弹窗阻塞。
    private static func daInfo(_ disk: String) -> [String: Any]? {
        guard let session = daSession,
              let daDisk = DADiskCreateFromBSDName(kCFAllocatorDefault, session, disk),
              let desc = DADiskCopyDescription(daDisk) as? [String: Any] else { return nil }
        let rawName = (desc[kDADiskDescriptionMediaNameKey as String] as? String) ?? disk
        let name = rawName.hasSuffix(" Media") ? String(rawName.dropLast(6)) : rawName
        let bus = (desc[kDADiskDescriptionDeviceProtocolKey as String] as? String) ?? "-"
        let upper = name.uppercased()
        let solidHint = bus == "Apple Fabric" || upper.contains("SSD") || upper.contains("NVME")
        return [
            "MediaName": name,
            "TotalSize": (desc[kDADiskDescriptionMediaSizeKey as String] as? NSNumber)?.uint64Value ?? 0,
            "BusProtocol": bus,
            "Internal": (desc[kDADiskDescriptionDeviceInternalKey as String] as? Bool) ?? false,
            "WholeDisk": (desc[kDADiskDescriptionMediaWholeKey as String] as? Bool) ?? false,
            "MediaLeaf": (desc[kDADiskDescriptionMediaLeafKey as String] as? Bool) ?? false,
            "MediaContent": (desc[kDADiskDescriptionMediaContentKey as String] as? String) ?? "",
            "SolidState": solidHint
        ]
    }

    /// 枚举物理整盘（排除 APFS 合成容器、磁盘映像等虚拟设备）。
    static func physicalDiskIDs() -> [String] {
        guard let list = plist("/usr/sbin/diskutil", ["list", "-plist"]),
              let entries = list["AllDisksAndPartitions"] as? [[String: Any]] else { return [] }
        var ids: [String] = []
        for entry in entries {
            guard let id = entry["DeviceIdentifier"] as? String,
                  let info = daInfo(id) else { continue }
            let whole = (info["WholeDisk"] as? Bool) ?? false
            guard whole else { continue }
            let bus = (info["BusProtocol"] as? String) ?? ""
            let name = (info["MediaName"] as? String) ?? ""
            let content = (info["MediaContent"] as? String) ?? ""
            let leaf = (info["MediaLeaf"] as? Bool) ?? false
            let busUpper = bus.uppercased()
            let lowerName = name.lowercased()
            if busUpper.contains("DISK IMAGE") || busUpper.contains("VIRTUAL") { continue }
            if lowerName.contains("disk image") || lowerName.contains("udif") { continue }
            if name == "AppleAPFSMedia" || content == "Apple_APFS_Container" || leaf { continue }
            ids.append(id)
        }
        return ids
    }

    private static func smartctlJSON(smartctl: String, disk: String) -> [String: Any]? {
        let result = Shell.run(smartctl, ["-aj", "/dev/\(disk)"], timeout: 8)
        guard let data = result.stdout.data(using: .utf8), !data.isEmpty,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if json["smart_status"] != nil || json["nvme_smart_health_information_log"] != nil
            || json["ata_smart_attributes"] != nil {
            return json
        }
        return nil
    }

    private static func maskSerial(_ serial: String?) -> String? {
        guard let serial = serial, !serial.isEmpty else { return nil }
        if serial.count <= 8 { return String(repeating: "•", count: max(4, serial.count)) }
        return "\(serial.prefix(4))••••••\(serial.suffix(4))"
    }

    private static func intValue(_ value: Any?) -> Int? {
        (value as? NSNumber)?.intValue
    }

    private static func uint64Value(_ value: Any?) -> UInt64? {
        (value as? NSNumber)?.uint64Value
    }

    static func readAll() -> [DiskHealthInfo] {
        let smartctl = smartctlPath()
        let infos = physicalDiskIDs().map { read(disk: $0, smartctl: smartctl) }
        return infos.sorted { a, b in
            if a.isInternal != b.isInternal { return a.isInternal }
            return a.device < b.device
        }
    }

    static func read(disk: String, smartctl: String? = smartctlPath()) -> DiskHealthInfo {
        let info = daInfo(disk) ?? [:]
        let mediaName = (info["MediaName"] as? String) ?? disk
        let capacity = uint64Value(info["TotalSize"]) ?? uint64Value(info["Size"]) ?? 0
        let bus = (info["BusProtocol"] as? String) ?? "-"
        let internalDisk = (info["Internal"] as? Bool) ?? false
        let solid = (info["SolidState"] as? Bool) ?? false
        let now = Date()

        if let smartctl = smartctl, let json = smartctlJSON(smartctl: smartctl, disk: disk) {
            let model = (json["model_name"] as? String) ?? (json["model_family"] as? String) ?? mediaName
            let firmware = (json["firmware_version"] as? String) ?? (json["revision"] as? String)
            let serial = maskSerial(json["serial_number"] as? String)
            let smartStatus = json["smart_status"] as? [String: Any]
            let passed = smartStatus?["passed"] as? Bool
            let version = ((json["smartctl"] as? [String: Any])?["version"] as? [NSNumber])?.map { $0.stringValue }.joined(separator: ".")
            let sourceBase = "smartctl \(version ?? "")".trimmingCharacters(in: .whitespaces)

            if let nvme = json["nvme_smart_health_information_log"] as? [String: Any] {
                let temp = intValue(nvme["temperature"])
                    ?? intValue((json["temperature"] as? [String: Any])?["current"])
                    ?? intValue(json["temperature"])
                let spare = intValue(nvme["available_spare"])
                    ?? intValue((json["spare_available"] as? [String: Any])?["current_percent"])
                let threshold = intValue(nvme["available_spare_threshold"])
                    ?? intValue((json["spare_available"] as? [String: Any])?["threshold_percent"])
                let used = intValue(nvme["percentage_used"])
                    ?? intValue((json["endurance_used"] as? [String: Any])?["current_percent"])
                let hours = intValue(nvme["power_on_hours"])
                    ?? intValue((json["power_on_time"] as? [String: Any])?["hours"])
                let cycles = intValue(nvme["power_cycles"]) ?? intValue(json["power_cycle_count"])
                return DiskHealthInfo(
                    id: disk, device: "/dev/\(disk)", model: model, capacityBytes: capacity,
                    busProtocol: bus, isInternal: internalDisk, isSolidState: solid,
                    firmware: firmware, serialMasked: serial,
                    smartAvailable: true, smartPassed: passed, smartStatusRaw: passed == true ? "PASSED" : "FAILED",
                    criticalWarning: intValue(nvme["critical_warning"]),
                    temperature: temp,
                    percentageUsed: used,
                    availableSpare: spare,
                    availableSpareThreshold: threshold,
                    dataUnitsReadBytes: uint64Value(nvme["data_units_read"]).map { $0 * 512_000 },
                    dataUnitsWrittenBytes: uint64Value(nvme["data_units_written"]).map { $0 * 512_000 },
                    hostReads: uint64Value(nvme["host_reads"]),
                    hostWrites: uint64Value(nvme["host_writes"]),
                    powerOnHours: hours,
                    powerCycles: cycles,
                    unsafeShutdowns: intValue(nvme["unsafe_shutdowns"]),
                    mediaErrors: intValue(nvme["media_errors"]),
                    errorLogEntries: intValue(nvme["num_err_log_entries"]),
                    controllerBusyMinutes: intValue(nvme["controller_busy_time"]),
                    reallocatedSectors: nil,
                    note: "NVMe SMART / Health Log (0x02) 只读查询，数据来自 smartctl。",
                    dataSource: "\(sourceBase) · NVMe", updatedAt: now)
            }

            if let ata = json["ata_smart_attributes"] as? [String: Any],
               let table = ata["table"] as? [[String: Any]] {
                func attribute(_ id: Int) -> Int? {
                    guard let row = table.first(where: { intValue($0["id"]) == id }) else { return nil }
                    guard let raw = row["raw"] as? [String: Any] else { return nil }
                    if let value = intValue(raw["value"]) { return value }
                    if let text = raw["string"] as? String {
                        return Int(text.split(separator: " ").first ?? "")
                    }
                    return nil
                }
                let hours = attribute(9) ?? intValue((json["power_on_time"] as? [String: Any])?["hours"])
                let temp = attribute(194) ?? attribute(190)
                let written = attribute(241).map { UInt64(max(0, $0)) * 512 }
                let read = attribute(242).map { UInt64(max(0, $0)) * 512 }
                return DiskHealthInfo(
                    id: disk, device: "/dev/\(disk)", model: model, capacityBytes: capacity,
                    busProtocol: bus, isInternal: internalDisk, isSolidState: solid,
                    firmware: firmware, serialMasked: serial,
                    smartAvailable: true, smartPassed: passed, smartStatusRaw: passed == true ? "PASSED" : "FAILED",
                    criticalWarning: nil,
                    temperature: temp,
                    percentageUsed: nil,
                    availableSpare: nil,
                    availableSpareThreshold: nil,
                    dataUnitsReadBytes: read,
                    dataUnitsWrittenBytes: written,
                    hostReads: nil,
                    hostWrites: nil,
                    powerOnHours: hours,
                    powerCycles: attribute(12),
                    unsafeShutdowns: nil,
                    mediaErrors: attribute(187),
                    errorLogEntries: nil,
                    controllerBusyMinutes: nil,
                    reallocatedSectors: attribute(5),
                    note: "ATA SMART 属性表只读查询，数据来自 smartctl。",
                    dataSource: "\(sourceBase) · ATA", updatedAt: now)
            }
        }

        // 回退：没有 smartctl 或接口不透传 SMART 时，仅展示可确认的设备信息，并说明原因。
        let statusRaw: String
        if smartctl == nil {
            statusRaw = "未检测"
        } else if bus.uppercased().contains("USB") {
            statusRaw = "USB 未透传"
        } else {
            statusRaw = "不可用"
        }
        let note: String
        if smartctl == nil {
            note = "未检测到 smartctl（smartmontools）。当前仅显示磁盘设备信息；安装 smartmontools 后可查看 SMART 状态、温度、寿命消耗、通电时间与累计读写量。"
        } else if bus.uppercased().contains("USB") {
            note = "该磁盘通过 USB 硬盘盒 / 转接器连接，当前接口未透传 SMART 数据（smartctl 无法读取）。容量与设备信息仍可正常查看；如需健康数据，可尝试改接 Thunderbolt / PCIe 或使用硬盘盒厂商工具。"
        } else {
            note = "smartctl 未能读取该设备的 SMART 日志（可能受接口或控制器限制），因此仅显示设备信息。"
        }
        return DiskHealthInfo(
            id: disk, device: "/dev/\(disk)", model: mediaName, capacityBytes: capacity,
            busProtocol: bus, isInternal: internalDisk, isSolidState: solid,
            firmware: nil, serialMasked: nil,
            smartAvailable: false, smartPassed: nil, smartStatusRaw: statusRaw,
            criticalWarning: nil, temperature: nil, percentageUsed: nil,
            availableSpare: nil, availableSpareThreshold: nil,
            dataUnitsReadBytes: nil, dataUnitsWrittenBytes: nil,
            hostReads: nil, hostWrites: nil, powerOnHours: nil, powerCycles: nil,
            unsafeShutdowns: nil, mediaErrors: nil, errorLogEntries: nil,
            controllerBusyMinutes: nil, reallocatedSectors: nil,
            note: note, dataSource: smartctl == nil ? "设备元数据（未安装 smartctl）" : "设备元数据（SMART 不可用）",
            updatedAt: now)
    }
}

final class DiskHealthStore: ObservableObject {
    @Published private(set) var disks: [DiskHealthInfo] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var smartctlAvailable: Bool?

    private var timer: Timer?
    private var busy = false

    var primaryDisk: DiskHealthInfo? {
        disks.first(where: { $0.isInternal }) ?? disks.first
    }

    func start() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        guard !busy else { return }
        busy = true
        isLoading = true
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let smartctl = DiskHealthReader.smartctlPath()
            let result = DiskHealthReader.readAll()
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.disks = result
                self.smartctlAvailable = smartctl != nil
                self.lastUpdated = Date()
                self.isLoading = false
                self.hasLoaded = true
                self.busy = false
            }
        }
    }
}
