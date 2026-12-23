import SwiftUI
import AppKit

func menuBarTitle(snapshot: SensorSnapshot, settings: AppSettings) -> String {
    var parts: [String] = []
    if settings.menuBarShowTemp, let temp = snapshot.temps.cpuAverage {
        parts.append(String(format: "%.0f°C", temp))
    }
    if settings.menuBarShowFan {
        if let fan = snapshot.fans.first {
            parts.append(String(format: "%.0f RPM", fan.actualRPM))
        } else {
            parts.append("无风扇")
        }
    }
    if settings.menuBarShowLoad {
        parts.append(String(format: "CPU %.0f%%", snapshot.cpuLoad * 100))
    }
    if settings.menuBarShowNet {
        parts.append("↓" + formatRate(snapshot.net.downloadBps))
    }
    return parts.isEmpty ? "Mac管家" : parts.joined(separator: " ")
}

struct MenuBarContent: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.openWindow) private var openWindow
    @State private var status = ""

    var body: some View {
        let s = store.snapshot
        Text("CPU \(formatTemperature(s.temps.cpuAverage)) · 负载 \(formatPercent(s.cpuLoad * 100))")
        Text("GPU \(s.gpu.map { formatPercent($0.utilization) } ?? "不可用") · 内存 \(formatPercent(s.memory.usage * 100))")
        if let fan = s.fans.first {
            Text(String(format: "风扇 %.0f rpm · 目标 %.0f rpm", fan.actualRPM, fan.targetRPM))
        } else {
            Text("风扇：被动散热")
        }
        Text("网络 ↓\(formatRate(s.net.downloadBps)) ↑\(formatRate(s.net.uploadBps))")
        if !status.isEmpty {
            Divider()
            Text(status)
        }
        Divider()
        Menu("风扇预设（需管理员授权）") {
            if let fan = s.fans.first {
                Button("恢复自动") { runHelper(["fanauto", "\(fan.index)"]) }
                Divider()
                Button("均衡 35%") { runHelper(["fan", "\(fan.index)", "\(Int(fan.minRPM + (fan.maxRPM - fan.minRPM) * 0.35))"]) }
                Button("性能 70%") { runHelper(["fan", "\(fan.index)", "\(Int(fan.minRPM + (fan.maxRPM - fan.minRPM) * 0.7))"]) }
                Button("全速") { runHelper(["fan", "\(fan.index)", "\(Int(fan.maxRPM))"]) }
            } else {
                Text("本机无风扇")
            }
        }
        Divider()
        Button("打开主窗口") {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "main")
        }
        Button("退出 Mac管家") {
            NSApp.terminate(nil)
        }
    }

    private func runHelper(_ args: [String]) {
        let storeRef = store
        DispatchQueue.global(qos: .userInitiated).async {
            let result = PrivilegedHelper.run(["--helper"] + args)
            DispatchQueue.main.async {
                switch result {
                case .success(let text): status = text
                case .failure(let error): status = "失败：\(error)"
                }
                storeRef.refreshNow()
            }
        }
    }
}
