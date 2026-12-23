import Foundation
import Darwin

struct CoreCluster: Identifiable, Hashable {
    let id: String
    let name: String
    let label: String
    let physical: Int
    let logical: Int
}

struct HardwareInfo {
    let chip: String
    let modelIdentifier: String
    let modelName: String
    let osVersion: String
    let osBuild: String
    let architecture: String
    let totalMemory: UInt64
    let clusters: [CoreCluster]
    let totalPhysicalCores: Int
    let totalLogicalCores: Int
    let isAppleSilicon: Bool
    let hostName: String

    var clusterSummary: String {
        if clusters.isEmpty { return "\(totalPhysicalCores) 核" }
        return clusters.map { "\($0.physical) \($0.label)" }.joined(separator: " + ")
    }
}

enum SystemInfo {
    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buf = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return nil }
        return String(cString: buf)
    }

    static func sysctlInt(_ name: String) -> Int? {
        var value: Int64 = 0
        var size = MemoryLayout<Int64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }

    static func sysctlUInt64(_ name: String) -> UInt64? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return value
    }

    /// 已发布 Apple Silicon Mac 机型标识 → 市场名称（未收录的返回机型标识）
    private static let modelNames: [String: String] = [
        "MacBookAir10,1": "MacBook Air (M1, 2020)",
        "MacBookPro17,1": "MacBook Pro 13 英寸 (M1, 2020)",
        "MacBookPro18,3": "MacBook Pro 14 英寸 (M1 Pro, 2021)",
        "MacBookPro18,4": "MacBook Pro 14 英寸 (M1 Max, 2021)",
        "MacBookPro18,1": "MacBook Pro 16 英寸 (M1 Pro, 2021)",
        "MacBookPro18,2": "MacBook Pro 16 英寸 (M1 Max, 2021)",
        "Mac13,1": "Mac Studio (M1 Max, 2022)",
        "Mac13,2": "Mac Studio (M1 Ultra, 2022)",
        "Mac14,2": "MacBook Air 13 英寸 (M2, 2022)",
        "Mac14,7": "MacBook Pro 13 英寸 (M2, 2022)",
        "Mac14,15": "MacBook Air 15 英寸 (M2, 2023)",
        "Mac14,5": "MacBook Pro 14 英寸 (M2 Max, 2023)",
        "Mac14,6": "MacBook Pro 16 英寸 (M2 Max, 2023)",
        "Mac14,9": "MacBook Pro 14 英寸 (M2 Pro, 2023)",
        "Mac14,10": "MacBook Pro 16 英寸 (M2 Pro, 2023)",
        "Mac14,3": "Mac mini (M2, 2023)",
        "Mac14,12": "Mac Studio (M2 Max/Ultra, 2023)",
        "Mac14,13": "Mac Studio (M2 Max, 2023)",
        "Mac14,14": "Mac Studio (M2 Ultra, 2023)",
        "Mac15,3": "MacBook Pro 14 英寸 (M3, 2023)",
        "Mac15,6": "MacBook Pro 14 英寸 (M3 Pro, 2023)",
        "Mac15,8": "MacBook Pro 14 英寸 (M3 Max, 2023)",
        "Mac15,7": "MacBook Pro 16 英寸 (M3 Pro, 2023)",
        "Mac15,9": "MacBook Pro 16 英寸 (M3 Max, 2023)",
        "Mac15,12": "MacBook Air 13 英寸 (M3, 2024)",
        "Mac15,13": "MacBook Air 15 英寸 (M3, 2024)",
        "Mac15,4": "iMac 24 英寸 (M3, 2023)",
        "Mac15,5": "iMac 24 英寸 (M3, 2023)",
        "Mac15,10": "MacBook Pro 14 英寸 (M4, 2024)",
        "Mac15,11": "MacBook Pro 14 英寸 (M4 Pro, 2024)",
        "Mac16,1": "MacBook Pro 14 英寸 (M4, 2024)",
        "Mac16,5": "MacBook Pro 16 英寸 (M4 Max, 2024)",
        "Mac16,6": "MacBook Pro 14 英寸 (M4 Max, 2024)",
        "Mac16,7": "MacBook Pro 16 英寸 (M4 Pro, 2024)",
        "Mac16,8": "MacBook Pro 14 英寸 (M4 Pro, 2024)",
        "Mac16,11": "MacBook Pro 14 英寸 (M4, 2024)",
        "Mac16,12": "MacBook Air 13 英寸 (M4, 2025)",
        "Mac16,13": "MacBook Air 15 英寸 (M4, 2025)",
        "Mac16,10": "Mac mini (M4, 2024)",
        "Mac16,9": "Mac Studio (M4 Max, 2025)",
        "Mac15,14": "Mac Studio (M3 Ultra, 2025)",
        "Mac15,15": "Mac mini (M4 Pro, 2024)",
        "Mac13,7": "Mac mini (M2 Pro, 2023)",
        "Mac18,5": "Mac mini (M6, 2026)"
    ]

    static func hardware() -> HardwareInfo {
        let chip = sysctlString("machdep.cpu.brand_string") ?? "Apple Silicon"
        let modelId = sysctlString("hw.model") ?? "Mac"
        let modelName = modelNames[modelId] ?? "Mac (\(modelId))"
        let osVersion = sysctlString("kern.osproductversion") ?? ProcessInfo.processInfo.operatingSystemVersionString
        let osBuild = sysctlString("kern.osversion") ?? "-"
        let mem = sysctlUInt64("hw.memsize") ?? ProcessInfo.processInfo.physicalMemory
        let logical = sysctlInt("hw.logicalcpu") ?? ProcessInfo.processInfo.processorCount
        let physical = sysctlInt("hw.physicalcpu") ?? logical

        var clusters: [CoreCluster] = []
        for level in 0..<3 {
            guard let name = sysctlString("hw.perflevel\(level).name") else { continue }
            let p = sysctlInt("hw.perflevel\(level).physicalcpu") ?? 0
            let l = sysctlInt("hw.perflevel\(level).logicalcpu") ?? p
            guard p > 0 || l > 0 else { continue }
            let label: String
            switch name.lowercased() {
            case "performance": label = "性能核"
            case "efficiency": label = "能效核"
            case "super": label = "超级核"
            default: label = name
            }
            clusters.append(CoreCluster(id: "level\(level)", name: name, label: label, physical: p, logical: l))
        }
        if clusters.isEmpty {
            clusters.append(CoreCluster(id: "std", name: "CPU", label: "核心", physical: physical, logical: logical))
        }

        #if arch(arm64)
        let isAS = chip.contains("Apple")
        #else
        let isAS = false
        #endif

        return HardwareInfo(
            chip: chip,
            modelIdentifier: modelId,
            modelName: modelName,
            osVersion: osVersion,
            osBuild: osBuild,
            architecture: "arm64",
            totalMemory: mem,
            clusters: clusters,
            totalPhysicalCores: physical,
            totalLogicalCores: logical,
            isAppleSilicon: isAS,
            hostName: ProcessInfo.processInfo.hostName
        )
    }
}
