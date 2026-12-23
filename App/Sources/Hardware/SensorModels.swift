import Foundation

struct TempCluster: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let shortName: String
    let average: Double
    let peak: Double
    let minimum: Double
    let sensorCount: Int
}

struct TemperatureSet: Hashable {
    var clusters: [TempCluster] = []

    func cluster(_ name: String) -> TempCluster? {
        clusters.first { $0.name == name }
    }

    /// 主温度：优先 CPU 性能核均值，逐级回退。
    var cpuAverage: Double? {
        for candidate in ["CPU 性能核", "CPU 能效核", "GPU"] {
            if let c = cluster(candidate) { return c.average }
        }
        return clusters.first?.average
    }

    var cpuPeak: Double? {
        let names = ["CPU 性能核", "CPU 能效核"]
        return clusters.filter { names.contains($0.name) }.map { $0.peak }.max()
    }

    var overallPeak: Double? {
        clusters.map { $0.peak }.max()
    }
}

struct FanInfo: Identifiable, Hashable {
    let index: Int
    let actualRPM: Double
    let minRPM: Double
    let maxRPM: Double
    let targetRPM: Double

    var id: Int { index }
    var isAtMinimum: Bool { targetRPM <= minRPM + 1 }
    var isManual: Bool { !isAtMinimum && maxRPM > minRPM }
    var name: String { index == 0 ? "主风扇" : "风扇 \(index + 1)" }
}

struct MemoryInfo: Hashable {
    let total: UInt64
    let used: UInt64
    let appMemory: UInt64
    let wired: UInt64
    let compressed: UInt64
    let cached: UInt64
    let swapTotal: UInt64
    let swapUsed: UInt64

    var usage: Double { total > 0 ? min(1, Double(used) / Double(total)) : 0 }
}

struct GPUInfo: Hashable {
    let name: String
    let utilization: Double
    let rendererUtilization: Double
    let inUseMemory: UInt64
    let allocatedMemory: UInt64
}

struct BatteryInfo: Hashable {
    let present: Bool
    let percentage: Double
    let isCharging: Bool
    let isPluggedIn: Bool
    let fullyCharged: Bool
    let cycleCount: Int
    let designCapacity: Int
    let maxCapacity: Int
    let healthPercent: Double?
    let condition: String
    let voltage: Double
    let amperage: Double
    let powerWatts: Double
    let temperature: Double?
    let minutesRemaining: Int?
    let timeIsCharging: Bool

    static let absent = BatteryInfo(present: false, percentage: 0, isCharging: false, isPluggedIn: false,
                                    fullyCharged: false, cycleCount: 0, designCapacity: 0, maxCapacity: 0,
                                    healthPercent: nil, condition: "不适用", voltage: 0, amperage: 0,
                                    powerWatts: 0, temperature: nil, minutesRemaining: nil, timeIsCharging: false)
}

struct DiskInfo: Hashable {
    let name: String
    let total: UInt64
    let available: UInt64
    let used: UInt64
    var usage: Double { total > 0 ? Double(used) / Double(total) : 0 }
}

struct NetInfo: Hashable {
    let interfaceName: String
    let ipv4: String
    let uploadBps: Double
    let downloadBps: Double
    let totalUploaded: UInt64
    let totalDownloaded: UInt64
}

struct PowerSettings: Hashable {
    let lowPowerMode: Bool?
    let sleepMinutes: Int?
    let displaySleepMinutes: Int?
    let diskSleepMinutes: Int?
    let raw: [String: String]
}

struct SensorSnapshot {
    var timestamp = Date()
    var cpuLoad: Double = 0
    var perCoreLoad: [Double] = []
    var temps = TemperatureSet()
    var fans: [FanInfo] = []
    var memory = MemoryInfo(total: 0, used: 0, appMemory: 0, wired: 0, compressed: 0, cached: 0,
                            swapTotal: 0, swapUsed: 0)
    var gpu: GPUInfo?
    var battery = BatteryInfo.absent
    var disk = DiskInfo(name: "Macintosh HD", total: 0, available: 0, used: 0)
    var net = NetInfo(interfaceName: "-", ipv4: "-", uploadBps: 0, downloadBps: 0,
                      totalUploaded: 0, totalDownloaded: 0)
    var thermalState: ProcessInfo.ThermalState = .nominal
    var loadAverage: (Double, Double, Double) = (0, 0, 0)
    var uptime: TimeInterval = 0
}

extension ProcessInfo.ThermalState {
    var label: String {
        switch self {
        case .nominal: return "正常"
        case .fair: return "偏高"
        case .serious: return "严重"
        case .critical: return "危急"
        @unknown default: return "未知"
        }
    }
}
