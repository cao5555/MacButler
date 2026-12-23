import Foundation
import Darwin
import IOKit
import IOKit.ps

/// 真实硬件数据采集：AppleSMC 温度/风扇、host_processor_info、host_statistics64、
/// IOAccelerator GPU 统计、AppleSmartBattery、getifaddrs 网络计数。
/// 通道读不到时返回空值，由界面标注「不可用」，不填充假数据。
final class SensorReader {
    private let smc = SMCEndpoint.shared
    private var tempBuckets: [(name: String, short: String, metas: [SMCEndpoint.KeyMeta])] = []
    private var previousTicks: [[UInt64]] = []
    private var previousNet: (up: UInt64, down: UInt64, time: TimeInterval)?
    private var pageSize: UInt64 = 16384
    private(set) var fanCount: Int = 0
    let hardware: HardwareInfo

    init() {
        hardware = SystemInfo.hardware()
        var size: vm_size_t = 0
        if host_page_size(mach_host_self(), &size) == KERN_SUCCESS, size > 0 {
            pageSize = UInt64(size)
        }
        discoverSensors()
        fanCount = detectFanCount()
    }

    // MARK: - 传感器发现

    private func discoverSensors() {
        let keys = smc.allKeys().filter { $0.hasPrefix("T") }
        let definitions: [(String, String, String)] = [
            ("CPU 性能核", "P核", "Tp"),
            ("CPU 能效核", "E核", "Ts"),
            ("GPU", "GPU", "Tg"),
            ("机身与 SSD", "SSD", "TH"),
            ("电池", "电池", "TB"),
            ("无线与环境", "环境", "TW")
        ]
        tempBuckets = definitions.compactMap { name, short, prefix in
            let metas = keys.filter { $0.hasPrefix(prefix) }.compactMap { smc.meta(for: $0) }
                .filter { $0.dataType == 0x666c7420 && $0.dataSize == 4 }
            guard !metas.isEmpty else { return nil }
            return (name, short, metas)
        }
    }

    private func detectFanCount() -> Int {
        var count = 0
        while count < 8, smc.meta(for: "F\(count)Ac") != nil { count += 1 }
        return count
    }

    // MARK: - 温度

    func readTemperatures() -> TemperatureSet {
        var clusters: [TempCluster] = []
        for bucket in tempBuckets {
            var values: [Double] = []
            for meta in bucket.metas {
                guard let raw = smc.read(meta.key, meta: meta)?.floatValue else { continue }
                let value = Double(raw)
                if value.isFinite && value > 1.0 && value < 130.0 {
                    values.append(value)
                }
            }
            guard !values.isEmpty else { continue }
            let avg = values.reduce(0, +) / Double(values.count)
            clusters.append(TempCluster(name: bucket.name, shortName: bucket.short,
                                        average: avg, peak: values.max() ?? avg,
                                        minimum: values.min() ?? avg, sensorCount: values.count))
        }
        return TemperatureSet(clusters: clusters)
    }

    // MARK: - 风扇

    func readFans() -> [FanInfo] {
        guard fanCount > 0 else { return [] }
        var fans: [FanInfo] = []
        for i in 0..<fanCount {
            guard let actual = smc.readFloat("F\(i)Ac"),
                  let mn = smc.readFloat("F\(i)Mn"),
                  let mx = smc.readFloat("F\(i)Mx"),
                  let tg = smc.readFloat("F\(i)Tg") else { continue }
            fans.append(FanInfo(index: i, actualRPM: Double(actual), minRPM: Double(mn),
                                maxRPM: Double(mx), targetRPM: Double(tg)))
        }
        return fans
    }

    // MARK: - CPU 负载

    func readCPUUsage() -> (total: Double, perCore: [Double]) {
        var cpuCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        let result = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &info, &infoCount)
        guard result == KERN_SUCCESS, let info = info else {
            return (0, previousTicks.map { _ in 0 })
        }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info),
                          vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride))
        }
        var current: [[UInt64]] = []
        current.reserveCapacity(Int(cpuCount))
        for cpu in 0..<Int(cpuCount) {
            let base = cpu * Int(CPU_STATE_MAX)
            current.append([
                UInt64(info[base + Int(CPU_STATE_USER)]),
                UInt64(info[base + Int(CPU_STATE_SYSTEM)]),
                UInt64(info[base + Int(CPU_STATE_IDLE)]),
                UInt64(info[base + Int(CPU_STATE_NICE)])
            ])
        }
        func diff(_ now: UInt64, _ prev: UInt64) -> Double {
            now >= prev ? Double(now - prev) : 0
        }
        var perCore: [Double] = []
        if previousTicks.count == current.count {
            var busySum = 0.0
            var totalSum = 0.0
            for i in 0..<current.count {
                let p = previousTicks[i]
                let c = current[i]
                let busy = diff(c[0], p[0]) + diff(c[1], p[1]) + diff(c[3], p[3])
                let idle = diff(c[2], p[2])
                let total = busy + idle
                let usage = total > 0 ? min(1, max(0, busy / total)) : 0
                perCore.append(usage)
                busySum += busy
                totalSum += total
            }
            previousTicks = current
            let overall = totalSum > 0 ? min(1, max(0, busySum / totalSum)) : 0
            return (overall, perCore)
        }
        previousTicks = current
        return (0, current.map { _ in 0 })
    }

    // MARK: - 内存

    func readMemory() -> MemoryInfo {
        let total = hardware.totalMemory
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, rebound, &count)
            }
        }
        guard kr == KERN_SUCCESS else {
            return MemoryInfo(total: total, used: 0, appMemory: 0, wired: 0, compressed: 0,
                              cached: 0, swapTotal: 0, swapUsed: 0)
        }
        let page = pageSize
        let purgeable = UInt64(stats.purgeable_count)
        let internalPages = UInt64(stats.internal_page_count)
        let app = (internalPages > purgeable ? internalPages - purgeable : 0) * page
        let wired = UInt64(stats.wire_count) * page
        let compressed = UInt64(stats.compressor_page_count) * page
        let cached = (UInt64(stats.external_page_count) + purgeable) * page
        let rawUsed = app + wired + compressed
        let used = min(total, rawUsed)
        var swapTotal: UInt64 = 0
        var swapUsed: UInt64 = 0
        var swap = xsw_usage()
        var swapSize = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swap, &swapSize, nil, 0) == 0 {
            swapTotal = swap.xsu_total
            swapUsed = swap.xsu_used
        }
        return MemoryInfo(total: total, used: used, appMemory: app, wired: wired,
                          compressed: compressed, cached: cached, swapTotal: swapTotal, swapUsed: swapUsed)
    }

    // MARK: - 磁盘

    func readDisk() -> DiskInfo {
        let url = URL(fileURLWithPath: "/")
        let keys: Set<URLResourceKey> = [.volumeNameKey, .volumeTotalCapacityKey,
                                         .volumeAvailableCapacityForImportantUsageKey,
                                         .volumeAvailableCapacityKey]
        if let values = try? url.resourceValues(forKeys: keys),
           let totalRaw = values.volumeTotalCapacity, totalRaw > 0 {
            let total = UInt64(totalRaw)
            let availableRaw = values.volumeAvailableCapacityForImportantUsage ?? Int64(values.volumeAvailableCapacity ?? 0)
            let available = min(total, UInt64(max(0, availableRaw)))
            return DiskInfo(name: values.volumeName ?? "Macintosh HD", total: total,
                            available: available, used: total - available)
        }
        return DiskInfo(name: "Macintosh HD", total: 0, available: 0, used: 0)
    }

    // MARK: - 网络

    private func ipv4Address(for name: String) -> String {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return "-" }
        defer { freeifaddrs(ifaddr) }
        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let p = pointer {
            let ifa = p.pointee
            if let addr = ifa.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET),
               String(cString: ifa.ifa_name) == name {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let len = socklen_t(addr.pointee.sa_len)
                if getnameinfo(addr, len, &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                    return String(cString: host)
                }
            }
            pointer = ifa.ifa_next
        }
        return "-"
    }

    private func readInterfaceTotals() -> (name: String, ipv4: String, up: UInt64, down: UInt64) {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return ("-", "-", 0, 0) }
        defer { freeifaddrs(ifaddr) }
        var best: (name: String, ipv4: String, up: UInt64, down: UInt64)?
        var bestScore: UInt64 = 0
        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let p = pointer {
            let ifa = p.pointee
            let flags = Int32(ifa.ifa_flags)
            if (flags & IFF_LOOPBACK) == 0, (flags & IFF_UP) != 0,
               let addr = ifa.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK),
               let data = ifa.ifa_data {
                let name = String(cString: ifa.ifa_name)
                let isVirtual = name.hasPrefix("utun") || name.hasPrefix("awdl") || name.hasPrefix("llw")
                    || name.hasPrefix("bridge") || name.hasPrefix("anpi")
                if isVirtual {
                    pointer = ifa.ifa_next
                    continue
                }
                let traffic = data.assumingMemoryBound(to: if_data.self).pointee
                let up = UInt64(traffic.ifi_obytes)
                let down = UInt64(traffic.ifi_ibytes)
                var score = up &+ down
                let ipv4 = ipv4Address(for: name)
                if ipv4 != "-" { score |= (UInt64(1) << 62) }
                if name.hasPrefix("en") { score |= (UInt64(1) << 61) }
                if score >= bestScore {
                    bestScore = score
                    best = (name, ipv4, up, down)
                }
            }
            pointer = ifa.ifa_next
        }
        return best ?? ("-", "-", 0, 0)
    }

    func readNetwork() -> NetInfo {
        let now = Date().timeIntervalSince1970
        let totals = readInterfaceTotals()
        var upRate = 0.0
        var downRate = 0.0
        if let prev = previousNet {
            let dt = now - prev.time
            if dt > 0.05 {
                upRate = totals.up >= prev.up ? Double(totals.up - prev.up) / dt : 0
                downRate = totals.down >= prev.down ? Double(totals.down - prev.down) / dt : 0
            }
        }
        previousNet = (totals.up, totals.down, now)
        return NetInfo(interfaceName: totals.name, ipv4: totals.ipv4, uploadBps: upRate,
                       downloadBps: downRate, totalUploaded: totals.up, totalDownloaded: totals.down)
    }

    // MARK: - GPU

    func readGPU() -> GPUInfo? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }
        var best: GPUInfo?
        var service = IOIteratorNext(iterator)
        while service != 0 {
            var unmanaged: Unmanaged<CFMutableDictionary>?
            let kr = IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0)
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
            guard kr == KERN_SUCCESS,
                  let dict = unmanaged?.takeRetainedValue() as? [String: Any],
                  let stats = dict["PerformanceStatistics"] as? [String: Any] else { continue }
            let util = (stats["Device Utilization %"] as? NSNumber)?.doubleValue ?? 0
            let renderer = (stats["Renderer Utilization %"] as? NSNumber)?.doubleValue ?? 0
            let inUse = (stats["In use system memory"] as? NSNumber)?.uint64Value ?? 0
            let alloc = (stats["Alloc system memory"] as? NSNumber)?.uint64Value ?? 0
            let name = (dict["model"] as? String) ?? hardware.chip
            let candidate = GPUInfo(name: name, utilization: min(100, max(0, util)),
                                    rendererUtilization: min(100, max(0, renderer)),
                                    inUseMemory: inUse, allocatedMemory: alloc)
            if let existing = best {
                if candidate.utilization + Double(candidate.inUseMemory) / 1_048_576.0 >
                    existing.utilization + Double(existing.inUseMemory) / 1_048_576.0 {
                    best = candidate
                }
            } else {
                best = candidate
            }
        }
        return best
    }

    // MARK: - 电池

    func readBattery() -> BatteryInfo {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return .absent }
        defer { IOObjectRelease(service) }
        var unmanaged: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = unmanaged?.takeRetainedValue() as? [String: Any] else { return .absent }
        func int(_ key: String) -> Int? {
            if let n = dict[key] as? NSNumber { return n.intValue }
            return dict[key] as? Int
        }
        func bool(_ key: String) -> Bool {
            if let n = dict[key] as? NSNumber { return n.boolValue }
            return (dict[key] as? Bool) ?? false
        }
        let design = int("DesignCapacity") ?? 0
        let maxCapacity = int("MaxCapacity") ?? 0
        let rawMax = int("AppleRawMaxCapacity") ?? int("NominalChargeCapacity") ?? 0
        let current = int("CurrentCapacity") ?? 0
        let rawCurrent = int("AppleRawCurrentCapacity") ?? 0
        guard design > 0, maxCapacity > 1 || rawMax > 1 else { return .absent }

        var percentage = 0.0
        if maxCapacity > 0, current > 0 {
            percentage = Double(current) / Double(maxCapacity) * 100
        } else if rawMax > 0, rawCurrent > 0 {
            percentage = Double(rawCurrent) / Double(rawMax) * 100
        }
        percentage = min(100, max(0, percentage))

        var health: Double?
        if rawMax > 0, design > 0 {
            health = min(120, Double(rawMax) / Double(design) * 100)
        }
        let conditionRaw = (dict["BatteryHealth"] as? String) ?? (dict["Condition"] as? String) ?? ""
        let condition: String
        switch conditionRaw.lowercased() {
        case "good": condition = "正常"
        case "fair": condition = "一般"
        case "poor": condition = "建议维修"
        case "check battery": condition = "请检查电池"
        default:
            if let h = health {
                condition = h >= 80 ? "正常" : "建议维修"
            } else {
                condition = "正常"
            }
        }

        let voltageMV = Double(int("Voltage") ?? 0)
        let instant = int("InstantAmperage") ?? 0
        let rawAmperage = int("Amperage") ?? 0
        let amperageMA = Double(instant != 0 ? instant : rawAmperage)
        let watts = abs(voltageMV * amperageMA) / 1_000_000.0
        let tempRaw = int("Temperature")
        let temperature = tempRaw.flatMap { $0 > 0 ? Double($0) / 100.0 : nil }

        let isCharging = bool("IsCharging")
        let plugged = bool("ExternalConnected")
        let fully = bool("FullyCharged")
        var minutes: Int?
        if isCharging {
            let toFull = int("AvgTimeToFull") ?? 0
            if toFull > 0 && toFull < 65535 { minutes = toFull }
        } else if !fully {
            let remaining = int("TimeRemaining") ?? 0
            if remaining > 0 && remaining < 65535 { minutes = remaining }
        }

        return BatteryInfo(present: true, percentage: percentage, isCharging: isCharging,
                           isPluggedIn: plugged, fullyCharged: fully,
                           cycleCount: int("CycleCount") ?? 0, designCapacity: design,
                           maxCapacity: rawMax > 0 ? rawMax : maxCapacity, healthPercent: health,
                           condition: condition, voltage: voltageMV / 1000.0,
                           amperage: amperageMA / 1000.0, powerWatts: watts,
                           temperature: temperature, minutesRemaining: minutes,
                           timeIsCharging: isCharging)
    }

    // MARK: - 采样

    func sample() -> SensorSnapshot {
        var s = SensorSnapshot()
        s.timestamp = Date()
        let cpu = readCPUUsage()
        s.cpuLoad = cpu.total
        s.perCoreLoad = cpu.perCore
        s.temps = readTemperatures()
        s.fans = readFans()
        s.memory = readMemory()
        s.gpu = readGPU()
        s.battery = readBattery()
        s.disk = readDisk()
        s.net = readNetwork()
        s.thermalState = ProcessInfo.processInfo.thermalState
        var avg = [Double](repeating: 0, count: 3)
        let loaded = avg.withUnsafeMutableBufferPointer { getloadavg($0.baseAddress, 3) }
        if loaded == 3 {
            s.loadAverage = (avg[0], avg[1], avg[2])
        }
        s.uptime = ProcessInfo.processInfo.systemUptime
        return s
    }
}
