import Foundation
import AppKit
import UniformTypeIdentifiers

enum SystemDiagnostics {
    static func timestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }

    static func report(hardware: HardwareInfo, snapshot: SensorSnapshot, power: PowerSettings) -> [String: Any] {
        let smc = SMCEndpoint.shared
        let sensors = smc.allFloatSensors()
        var sensorMap: [String: Double] = [:]
        for s in sensors { sensorMap[s.key] = Double(s.value) }
        let temps: [[String: Any]] = snapshot.temps.clusters.map {
            ["name": $0.name, "short": $0.shortName, "average": $0.average, "peak": $0.peak,
             "minimum": $0.minimum, "sensors": $0.sensorCount]
        }
        let fans: [[String: Any]] = snapshot.fans.map {
            ["index": $0.index, "actualRPM": $0.actualRPM, "minRPM": $0.minRPM,
             "maxRPM": $0.maxRPM, "targetRPM": $0.targetRPM]
        }
        var report: [String: Any] = [
            "tool": "Mac管家 MacButler · Apple Silicon arm64 版",
            "version": "3.0.0-arm64",
            "generatedAt": ISO8601DateFormatter().string(from: Date()),
            "architecture": "arm64",
            "hardware": [
                "chip": hardware.chip,
                "modelIdentifier": hardware.modelIdentifier,
                "modelName": hardware.modelName,
                "osVersion": hardware.osVersion,
                "osBuild": hardware.osBuild,
                "memoryBytes": hardware.totalMemory,
                "physicalCores": hardware.totalPhysicalCores,
                "logicalCores": hardware.totalLogicalCores,
                "clusters": hardware.clusters.map { ["name": $0.name, "label": $0.label, "physical": $0.physical, "logical": $0.logical] }
            ],
            "channels": [
                "smcOpened": smc.isOpen,
                "smcError": smc.openError ?? "",
                "fanCount": snapshot.fans.count,
                "temperatureClusters": snapshot.temps.clusters.count,
                "gpuAcceleratorAvailable": snapshot.gpu != nil,
                "batteryPresent": snapshot.battery.present,
                "lowPowerModeKeyAvailable": power.lowPowerMode != nil
            ],
            "temperatures": temps,
            "fans": fans,
            "smcFloatSensors": sensorMap,
            "memory": ["total": snapshot.memory.total, "used": snapshot.memory.used,
                       "app": snapshot.memory.appMemory, "wired": snapshot.memory.wired,
                       "compressed": snapshot.memory.compressed, "swapTotal": snapshot.memory.swapTotal,
                       "swapUsed": snapshot.memory.swapUsed],
            "disk": ["name": snapshot.disk.name, "total": snapshot.disk.total,
                     "available": snapshot.disk.available, "used": snapshot.disk.used],
            "network": ["interface": snapshot.net.interfaceName, "ipv4": snapshot.net.ipv4,
                        "uploadBps": snapshot.net.uploadBps, "downloadBps": snapshot.net.downloadBps],
            "thermalState": snapshot.thermalState.label,
            "power": ["lowPowerMode": power.lowPowerMode.map { $0 ? "on" : "off" } ?? "unknown",
                      "sleepMinutes": power.sleepMinutes ?? -1,
                      "displaySleepMinutes": power.displaySleepMinutes ?? -1]
        ]
        if let gpu = snapshot.gpu {
            report["gpu"] = ["name": gpu.name, "utilization": gpu.utilization,
                             "rendererUtilization": gpu.rendererUtilization,
                             "inUseMemory": gpu.inUseMemory, "allocatedMemory": gpu.allocatedMemory]
        }
        if snapshot.battery.present {
            let b = snapshot.battery
            report["battery"] = ["percentage": b.percentage, "isCharging": b.isCharging,
                                 "isPluggedIn": b.isPluggedIn, "cycleCount": b.cycleCount,
                                 "designCapacity": b.designCapacity, "maxCapacity": b.maxCapacity,
                                 "healthPercent": b.healthPercent ?? -1, "condition": b.condition,
                                 "voltage": b.voltage, "amperage": b.amperage, "powerWatts": b.powerWatts,
                                 "temperature": b.temperature ?? -1]
        }
        return report
    }

    static func exportJSON(hardware: HardwareInfo, snapshot: SensorSnapshot, power: PowerSettings) -> URL? {
        let panel = NSSavePanel()
        panel.title = "导出诊断包"
        panel.nameFieldStringValue = "MacButler-arm64-诊断-\(timestamp()).json"
        panel.allowedContentTypes = [.json]
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        let dict = report(hardware: hardware, snapshot: snapshot, power: power)
        guard let data = try? JSONSerialization.data(withJSONObject: dict, options: [.prettyPrinted, .sortedKeys]) else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    static func summaryText(hardware: HardwareInfo, snapshot: SensorSnapshot, power: PowerSettings) -> String {
        var lines: [String] = []
        lines.append("Mac管家 · Apple Silicon arm64 诊断摘要")
        lines.append("机型: \(hardware.modelName) (\(hardware.modelIdentifier)) · \(hardware.chip)")
        lines.append("系统: macOS \(hardware.osVersion) (\(hardware.osBuild)) · arm64")
        lines.append("核心: \(hardware.clusterSummary)，线程 \(hardware.totalLogicalCores)")
        lines.append("内存: \(formatBytes(hardware.totalMemory))，已用 \(formatBytes(snapshot.memory.used)) (\(formatPercent(snapshot.memory.usage * 100)))")
        lines.append("CPU 负载: \(formatPercent(snapshot.cpuLoad * 100)) · 热压力 \(snapshot.thermalState.label)")
        for c in snapshot.temps.clusters {
            lines.append(String(format: "温度 %@: 平均 %.1f°C · 最高 %.1f°C (%d 路)", c.name, c.average, c.peak, c.sensorCount))
        }
        if snapshot.fans.isEmpty {
            lines.append("风扇: 无（被动散热）")
        } else {
            for f in snapshot.fans {
                lines.append(String(format: "风扇 %d: 实际 %.0f rpm · 目标 %.0f rpm · 范围 %.0f-%.0f rpm",
                                    f.index, f.actualRPM, f.targetRPM, f.minRPM, f.maxRPM))
            }
        }
        if let gpu = snapshot.gpu {
            lines.append(String(format: "GPU %@: 使用率 %.0f%% · 占用 %.0f MB", gpu.name, gpu.utilization, Double(gpu.inUseMemory) / 1_048_576.0))
        } else {
            lines.append("GPU: 不可用")
        }
        if snapshot.battery.present {
            let b = snapshot.battery
            lines.append(String(format: "电池: %.0f%% · 循环 %d 次 · 健康 %@ · %@",
                                b.percentage, b.cycleCount, b.healthPercent.map { String(format: "%.1f%%", $0) } ?? "未知", b.condition))
        } else {
            lines.append("电池: 不适用（无内置电池）")
        }
        lines.append("磁盘: \(snapshot.disk.name) 已用 \(formatBytes(snapshot.disk.used)) / \(formatBytes(snapshot.disk.total))")
        lines.append("网络: \(snapshot.net.interfaceName) \(snapshot.net.ipv4) ↓\(formatRate(snapshot.net.downloadBps)) ↑\(formatRate(snapshot.net.uploadBps))")
        lines.append("低电量模式: \(power.lowPowerMode.map { $0 ? "开启" : "关闭" } ?? "不可用")")
        return lines.joined(separator: "\n")
    }
}
