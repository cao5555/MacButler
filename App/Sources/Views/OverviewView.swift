import SwiftUI

struct OverviewView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @ObservedObject var diskStore: DiskHealthStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = app.palette(for: scheme)
        let s = store.snapshot
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                machineHeader(palette, snapshot: s)
                HStack(alignment: .top, spacing: 12) {
                    cpuCard(palette, snapshot: s)
                        .frame(maxWidth: .infinity)
                        .frame(height: 226)
                    VStack(spacing: 14) {
                        gpuCard(palette, snapshot: s).frame(height: 106)
                        fanCard(palette, snapshot: s).frame(height: 106)
                    }
                    .frame(width: 326)
                }
                HStack(alignment: .top, spacing: 12) {
                    memoryCard(palette, snapshot: s)
                    diskCard(palette, snapshot: s)
                    powerCard(palette, snapshot: s)
                    networkCard(palette, snapshot: s)
                }
                .frame(height: 152)
                loadCard(palette, snapshot: s).frame(height: 140)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
        }
    }

    // MARK: - 机型头部

    private func machineHeader(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let hw = store.hardware
        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(hw.modelName)
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text("已运行 \(formatUptime(snapshot.uptime))")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textTertiary)
            }
            HStack(spacing: 7) {
                Pill(text: hw.chip, color: palette.accent, filled: true)
                Pill(text: "\(hw.clusterSummary) · \(hw.totalLogicalCores) 线程", color: palette.cyan)
                Pill(text: formatBytes(hw.totalMemory) + " 统一内存", color: palette.purple)
                Pill(text: "macOS \(hw.osVersion) (\(hw.osBuild))", color: palette.textSecondary)
                Pill(text: "arm64 原生", color: palette.green)
                if hw.architecture != "arm64" {
                    Pill(text: "非 arm64", color: palette.red, filled: true)
                }
            }
        }
    }

    // MARK: - CPU

    private func cpuCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let temp = snapshot.temps.cpuAverage
        let peak = snapshot.temps.cpuPeak
        let tempColor: Color = {
            guard let t = temp else { return palette.textTertiary }
            if t >= 95 { return palette.red }
            if t >= 80 { return palette.orange }
            if t >= 65 { return palette.cyan }
            return palette.green
        }()
        let tempLabel: String = {
            guard let t = temp else { return "不可用" }
            if t >= 95 { return "过热" }
            if t >= 80 { return "偏热" }
            if t >= 65 { return "温热" }
            return "清爽"
        }()
        let loadHistory = store.history.map { Optional($0.cpuLoad * 100) }
        let tempHistory = store.history.map { $0.cpuTemp }
        return Card("CPU", icon: "cpu") {
            HStack(alignment: .center, spacing: 20) {
                VStack(spacing: 8) {
                    RingGauge(fraction: (temp ?? 0) / 110.0, color: tempColor, track: palette.stroke.opacity(0.55),
                              size: 134, lineWidth: 10,
                              value: temp.map { String(format: "%.0f", $0) } ?? "--", unit: "°C",
                              caption: "\(snapshot.thermalState.label) · 热压力")
                    HStack(spacing: 6) {
                        Text(tempLabel)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(tempColor)
                        Text("P核均值 · 峰值 \(formatTemperature(peak))")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textTertiary)
                    }
                }
                .frame(width: 160)

                VStack(alignment: .leading, spacing: 12) {
                    chartRow(palette: palette, title: "负载曲线",
                             value: formatPercent(snapshot.cpuLoad * 100), unitHint: "0–100%",
                             history: loadHistory, color: palette.accent, fixedMax: 100)
                    chartRow(palette: palette, title: "温度曲线",
                             value: formatTemperature(temp), unitHint: "20–110°C",
                             history: tempHistory, color: tempColor, fixedMin: 20, fixedMax: 110)
                    HStack(spacing: 14) {
                        legendStat(palette, "核心", "\(snapshot.perCoreLoad.count) 线程")
                        legendStat(palette, "最高温度", formatTemperature(snapshot.temps.overallPeak))
                        legendStat(palette, "近 5 分钟", "\(store.history.count) 个采样点")
                    }
                }
            }
        }
    }

    private func chartRow(palette: Palette, title: String, value: String, unitHint: String,
                          history: [Double?], color: Color, fixedMin: Double? = nil, fixedMax: Double? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                Text(value)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
                Spacer()
                Text(unitHint)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.textTertiary)
            }
            Sparkline(values: history, color: color, fixedMin: fixedMin, fixedMax: fixedMax, gridColor: palette.stroke.opacity(0.5))
                .frame(height: 38)
        }
    }

    private func legendStat(_ palette: Palette, _ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(palette.textTertiary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.textSecondary)
        }
    }

    // MARK: - GPU

    private func gpuCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        Card("GPU", icon: "photo.on.rectangle.angled") {
            if let gpu = snapshot.gpu {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(formatPercent(gpu.utilization))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(gpu.utilization < 1 ? palette.textSecondary : palette.accent)
                            .monospacedDigit()
                        Text("使用率")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                        Text(gpu.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.stroke.opacity(0.5))
                            Capsule().fill(palette.accent).frame(width: max(2, geo.size.width * CGFloat(gpu.utilization / 100)))
                        }
                    }
                    .frame(height: 4)
                    HStack {
                        Text("统一内存占用 \(formatBytes(gpu.inUseMemory))")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text("驱动分配 \(formatBytes(gpu.allocatedMemory))")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(palette.textTertiary)
                    }
                }
            } else {
                unavailable(palette, "IOAccelerator 通道不可用", detail: "未能读取 GPU 性能统计")
            }
        }
    }

    // MARK: - 风扇

    private func fanCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        Card("风扇", icon: "fanblades") {
            if let fan = snapshot.fans.first {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(String(format: "%.0f", fan.actualRPM))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.cyan)
                            .monospacedDigit()
                        Text("rpm")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                        Pill(text: fan.isManual ? "手动" : "自动", color: fan.isManual ? palette.orange : palette.green)
                    }
                    GeometryReader { geo in
                        let frac = fan.maxRPM > fan.minRPM ? (fan.actualRPM - fan.minRPM) / (fan.maxRPM - fan.minRPM) : 0
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.stroke.opacity(0.5))
                            Capsule().fill(palette.cyan).frame(width: max(2, geo.size.width * CGFloat(min(1, max(0, frac)))))
                        }
                    }
                    .frame(height: 4)
                    HStack {
                        Text("范围 \(String(format: "%.0f–%.0f", fan.minRPM, fan.maxRPM)) rpm")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text("目标 \(String(format: "%.0f", fan.targetRPM)) rpm")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(palette.textTertiary)
                    }
                }
            } else if snapshot.fans.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "leaf").foregroundStyle(palette.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("被动散热")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text("未检测到风扇通道（MacBook Air 等无风扇机型）")
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.textTertiary)
                    }
                }
            }
        }
    }

    // MARK: - 内存

    private func memoryCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let m = snapshot.memory
        return Card("内存", icon: "memorychip") {
            if m.total == 0 {
                unavailable(palette, "内存通道不可用", detail: "host_statistics64 读取失败")
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(formatPercent(m.usage * 100))
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(m.usage > 0.85 ? palette.orange : palette.accent)
                            .monospacedDigit()
                        Spacer(minLength: 4)
                        Text("\(formatBytes(m.used)) / \(formatBytes(m.total))")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    progressBar(palette, value: m.usage, color: m.usage > 0.85 ? palette.orange : palette.accent)
                    HStack(spacing: 0) {
                        memStat(palette, "应用内存", formatBytes(m.appMemory))
                        memStat(palette, "联动内存", formatBytes(m.wired))
                        memStat(palette, "已压缩", formatBytes(m.compressed))
                        memStat(palette, "缓存文件", formatBytes(m.cached))
                    }
                }
            }
        }
    }

    private func progressBar(_ palette: Palette, value: Double, color: Color, height: CGFloat = 5) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.stroke.opacity(0.45))
                Capsule().fill(color).frame(width: max(2, geo.size.width * CGFloat(min(1, max(0, value)))))
            }
        }
        .frame(height: height)
    }

    private func memStat(_ palette: Palette, _ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(palette.textTertiary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 存储

    private func diskCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let d = snapshot.disk
        return Card("存储", icon: "internaldrive") {
            if d.total == 0 {
                unavailable(palette, "磁盘通道不可用", detail: "未能读取宗卷容量")
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(formatPercent(d.usage * 100))
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(d.usage > 0.9 ? palette.red : palette.accent)
                            .monospacedDigit()
                        Spacer(minLength: 4)
                        Text("\(formatBytes(d.used)) / \(formatBytes(d.total))")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    progressBar(palette, value: d.usage, color: d.usage > 0.9 ? palette.red : palette.accent)
                    HStack(alignment: .firstTextBaseline) {
                        Text("可用 \(formatBytes(d.available))")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(diskHealthText)
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(diskHealthColor(palette))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
            }
        }
    }

    // MARK: - 电池 / 电源

    private func powerCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let b = snapshot.battery
        return Card(b.present ? "电池" : "电源", icon: b.present ? "battery.75percent" : "powerplug") {
            if b.present {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(formatPercent(b.percentage))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(b.percentage < 20 ? palette.red : palette.green)
                            .monospacedDigit()
                        Pill(text: b.isCharging ? "充电中" : (b.isPluggedIn ? (b.fullyCharged ? "已充满" : "已接电源") : "电池供电"),
                             color: b.isCharging ? palette.green : palette.accent)
                        Spacer()
                        Text(String(format: "%.1f V · %.2f A · %.1f W", b.voltage, b.amperage, b.powerWatts))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.stroke.opacity(0.5))
                            Capsule().fill(b.percentage < 20 ? palette.red : palette.green)
                                .frame(width: max(2, geo.size.width * CGFloat(b.percentage / 100)))
                        }
                    }
                    .frame(height: 6)
                    HStack(spacing: 0) {
                        memStat(palette, "健康度", b.healthPercent.map { String(format: "%.1f%%", $0) } ?? "不可用")
                        memStat(palette, "循环次数", "\(b.cycleCount) 次")
                        memStat(palette, "电池状态", b.condition)
                        memStat(palette, "电池温度", formatTemperature(b.temperature, placeholder: "不可用"))
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "desktopcomputer")
                            .foregroundStyle(palette.textTertiary)
                        Text("未检测到内置电池")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                        Spacer()
                        Pill(text: "台式 Mac", color: palette.textSecondary)
                    }
                    Text("本机为 Mac mini / 台式机型，AppleSmartBattery 无电池数据；MacBook 机型会自动显示电量、健康度、循环次数与充放电功率。")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - 网络

    private func networkCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let n = snapshot.net
        return Card("网络", icon: "network") {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(n.interfaceName) · \(n.ipv4)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("下行")
                            .font(.system(size: 10))
                            .foregroundStyle(palette.textTertiary)
                        Text(formatRate(n.downloadBps))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.green)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("上行")
                            .font(.system(size: 10))
                            .foregroundStyle(palette.textTertiary)
                        Text(formatRate(n.uploadBps))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.orange)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                Text("累计 ↓\(formatBytes(n.totalDownloaded)) ↑\(formatBytes(n.totalUploaded))")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
    }

    // MARK: - 系统负载

    private func loadCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        Card("系统负载", icon: "chart.bar") {
            HStack(alignment: .center, spacing: 20) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(formatPercent(snapshot.cpuLoad * 100))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.textPrimary)
                        .monospacedDigit()
                    Text("\(snapshot.perCoreLoad.count) 线程 · 系统内核算数")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textTertiary)
                    Spacer(minLength: 0)
                    Text(String(format: "负载 1/5/15 分  %.2f · %.2f · %.2f",
                                snapshot.loadAverage.0, snapshot.loadAverage.1, snapshot.loadAverage.2))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(palette.textSecondary)
                }
                .frame(width: 170, alignment: .leading)

                VStack(alignment: .leading, spacing: 4) {
                    CoreBars(values: snapshot.perCoreLoad, color: palette.accent, track: palette.stroke.opacity(0.45))
                        .frame(height: 62)
                    HStack {
                        Text("核心 1")
                        Spacer()
                        Text("核心 \(snapshot.perCoreLoad.count)")
                    }
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(palette.textTertiary)
                }
            }
        }
    }

    private var diskHealthText: String {
        diskStore.primaryDisk?.briefHealth ?? "SMART 检测中…"
    }

    private func diskHealthColor(_ palette: Palette) -> Color {
        guard let disk = diskStore.primaryDisk else { return palette.textTertiary }
        switch disk.level {
        case .good: return palette.green
        case .caution: return palette.orange
        case .risk: return palette.red
        case .unknown: return palette.textTertiary
        }
    }

    private func unavailable(_ palette: Palette, _ title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(palette.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textTertiary)
            }
        }
    }
}
