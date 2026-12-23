import Foundation
import Darwin

struct ProcessSample: Identifiable, Hashable {
    let pid: Int32
    let name: String
    let cpuPercent: Double
    let memoryBytes: UInt64
    var id: Int32 { pid }
}

/// 通过 libproc 采样进程 CPU%（两次 CPU 时间差）与物理内存占用。
final class ProcessSampler {
    private var previousCPU: [Int32: UInt64] = [:]
    private var previousTime: TimeInterval = 0

    func sample(limit: Int = 12) -> [ProcessSample] {
        let now = Date().timeIntervalSince1970
        let dt = previousTime > 0 ? now - previousTime : 0
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) + 64)
        let bytes = Int32(pids.count * MemoryLayout<pid_t>.size)
        let filled = pids.withUnsafeMutableBufferPointer { buffer in
            proc_listallpids(buffer.baseAddress, bytes)
        }
        guard filled > 0 else { return [] }

        var currentCPU: [Int32: UInt64] = [:]
        var samples: [ProcessSample] = []
        samples.reserveCapacity(Int(filled))

        for i in 0..<Int(filled) {
            let pid = pids[i]
            guard pid > 0 else { continue }
            var info = rusage_info_v4()
            let ok = withUnsafeMutablePointer(to: &info) { pointer -> Int32 in
                pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rebound in
                    proc_pid_rusage(pid, RUSAGE_INFO_V4, rebound)
                }
            }
            guard ok == 0 else { continue }
            let cpuTime = UInt64(info.ri_user_time) &+ UInt64(info.ri_system_time)
            currentCPU[pid] = cpuTime
            let memory = UInt64(info.ri_phys_footprint)
            var cpuPercent = 0.0
            if dt > 0.05, let prev = previousCPU[pid], cpuTime >= prev {
                cpuPercent = Double(cpuTime - prev) / 1_000_000_000.0 / dt * 100.0
            }
            samples.append(ProcessSample(pid: pid, name: processName(pid: pid),
                                         cpuPercent: cpuPercent, memoryBytes: memory))
        }
        previousCPU = currentCPU
        previousTime = now

        let sorted = samples.sorted { a, b in
            if abs(a.cpuPercent - b.cpuPercent) > 0.05 { return a.cpuPercent > b.cpuPercent }
            return a.memoryBytes > b.memoryBytes
        }
        return Array(sorted.prefix(limit))
    }

    private func processName(pid: Int32) -> String {
        var path = [CChar](repeating: 0, count: 4096)
        let len = proc_pidpath(pid, &path, UInt32(path.count))
        if len > 0 {
            let full = String(cString: path)
            return URL(fileURLWithPath: full).lastPathComponent
        }
        var name = [CChar](repeating: 0, count: 256)
        if proc_name(pid, &name, UInt32(name.count)) > 0 {
            return String(cString: name)
        }
        return "pid \(pid)"
    }
}
