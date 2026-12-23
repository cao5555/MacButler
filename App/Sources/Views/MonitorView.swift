import SwiftUI

struct MonitorView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.colorScheme) private var scheme
    @State private var metric: Metric = .temperature

    enum Metric: String, CaseIterable, Identifiable {
        case temperature, cpu, memory, gpu, network
        var id: String { rawValue }
        var title: String {
            switch self {
            case .temperature: return "CPU 温度"
            case .cpu: return "CPU 负载"
            case .memory: return "内存占用"
            case .gpu: return "GPU 使用率"
            case .network: return "网络下行"
            }
        }
        var unit: String {
            switch self {
            case .temperature: return "°C"
            case .cpu, .memory, .gpu: return "%"
            case .network: return "MB/s"
            }
        }
        var icon: String {
            switch self {
            case .temperature: return "thermometer.medium"
            case .cpu: return "cpu"
            case .memory: return "memorychip"
            case .gpu: return "photo.on.rectangle.angled"
            case .network: return "arrow.down.circle"
            }
        }
    }

    var body: some View {
        let palette = app.palette(for: scheme)
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                chartCard(palette)
                    .frame(height: 310)
                HStack(alignment: .top, spacing: 14) {
                    liveCard(palette)
                        .frame(width: 360)
                    processCard(palette)
                        .frame(maxWidth: .infinity)
                }
                .frame(minHeight: 300)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
    }

    private func series() -> [Double?] {
        switch metric {
        case .temperature: return store.history.map { $0.cpuTemp }
        case .cpu: return store.history.map { Optional($0.cpuLoad * 100) }
        case .memory: return store.history.map { Optional($0.memUsage * 100) }
        case .gpu: return store.history.map { $0.gpuUtil }
        case .network: return store.history.map { Optional($0.downBps / 1_048_576.0) }
        }
    }

    private func chartColor(_ palette: Palette) -> Color {
        switch metric {
        case .temperature: return palette.orange
        case .cpu: return palette.accent
        case .memory: return palette.purple
        case .gpu: return palette.cyan
        case .network: return palette.green
        }
    }

    private func chartCard(_ palette: Palette) -> some View {
        let values = series()
        let valid = values.compactMap { $0 }
        let current = valid.last
        let average = valid.isEmpty ? nil : valid.reduce(0, +) / Double(valid.count)
        let color = chartColor(palette)
        let fixedMin: Double? = metric == .temperature ? 20 : 0
        let fixedMax: Double? = (metric == .temperature) ? 110 : ((metric == .network) ? nil : 100)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: metric.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(color)
                    Text(metric.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(current.map { String(format: "%.1f %@", $0, metric.unit) } ?? "无读数")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                        .monospacedDigit()
                    Spacer()
                    if let avg = average {
                        Text(String(format: "平均 %.1f · 最大 %.1f · 最小 %.1f",
                                    avg, valid.max() ?? 0, valid.min() ?? 0))
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                    }
                }
                HStack(spacing: 8) {
                    ForEach(Metric.allCases) { item in
                        Button {
                            metric = item
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: item.icon).font(.system(size: 10.5, weight: .semibold))
                                Text(item.title).font(.system(size: 12, weight: .medium))
                            }
                            .foregroundStyle(metric == item ? Color.white : palette.textSecondary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(
                                Capsule().fill(metric == item ? color : palette.cardRaised)
                                    .overlay(Capsule().stroke(metric == item ? Color.clear : palette.stroke, lineWidth: 1))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Text("最近 5 分钟 · 每 \(String(format: "%.1f", app.sampleInterval))s 采样")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textTertiary)
                }
                ZStack {
                    Sparkline(values: values, color: color, lineWidth: 2.0, fixedMin: fixedMin,
                              fixedMax: fixedMax, gridLines: 4, gridColor: palette.stroke.opacity(0.5))
                        .padding(.trailing, 4)
                    if valid.count < 2 {
                        Text(metric == .gpu && store.snapshot.gpu == nil ? "GPU 通道不可用，暂无数据" : "正在采集趋势数据…")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.textTertiary)
                    }
                }
                .frame(maxHeight: .infinity)
                HStack {
                    Text(timeLabel(store.history.first?.time))
                    Spacer()
                    Text(timeLabel(store.history.last?.time))
                }
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(palette.textTertiary)
            }
        }
    }

    private func timeLabel(_ date: Date?) -> String {
        guard let date = date else { return "--:--:--" }
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: date)
    }

    private func liveCard(_ palette: Palette) -> some View {
        let s = store.snapshot
        return Card("实时读数", icon: "dot.radiowaves.left.and.right", fillHeight: true) {
            VStack(spacing: 9) {
                InfoRow(label: "CPU 温度 (P核均值)", value: formatTemperature(s.temps.cpuAverage))
                InfoRow(label: "CPU 峰值", value: formatTemperature(s.temps.cpuPeak))
                InfoRow(label: "CPU 负载", value: formatPercent(s.cpuLoad * 100))
                InfoRow(label: "GPU 使用率", value: s.gpu.map { formatPercent($0.utilization) } ?? "不可用",
                        valueColor: s.gpu == nil ? palette.textTertiary : nil)
                InfoRow(label: "内存占用", value: "\(formatPercent(s.memory.usage * 100)) · \(formatBytes(s.memory.used))")
                InfoRow(label: "内存交换", value: formatBytes(s.memory.swapUsed))
                InfoRow(label: "风扇转速", value: s.fans.first.map { String(format: "%.0f rpm", $0.actualRPM) } ?? "无风扇")
                InfoRow(label: "下行 / 上行", value: "\(formatRate(s.net.downloadBps)) / \(formatRate(s.net.uploadBps))")
                InfoRow(label: "热压力", value: s.thermalState.label,
                        valueColor: s.thermalState == .nominal ? palette.green : palette.orange)
                ForEach(s.temps.clusters) { cluster in
                    InfoRow(label: "\(cluster.name) (\(cluster.sensorCount) 路)",
                            value: String(format: "%.1f°C", cluster.average))
                }
            }
        }
    }

    private func processCard(_ palette: Palette) -> some View {
        Card("进程排行", icon: "list.number", fillHeight: true) {
            VStack(spacing: 0) {
                HStack {
                    Text("进程").frame(maxWidth: .infinity, alignment: .leading)
                    Text("CPU").frame(width: 74, alignment: .trailing)
                    Text("内存").frame(width: 92, alignment: .trailing)
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(palette.textTertiary)
                .padding(.bottom, 6)
                Rectangle().fill(palette.stroke.opacity(0.5)).frame(height: 1)
                if store.processes.isEmpty {
                    Spacer()
                    Text("正在采样进程…")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.textTertiary)
                    Spacer()
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 0) {
                            ForEach(Array(store.processes.enumerated()), id: \.element.id) { index, p in
                                HStack(spacing: 8) {
                                    Text("\(index + 1)")
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundStyle(palette.textTertiary)
                                        .frame(width: 18, alignment: .leading)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(p.name)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(palette.textPrimary)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                        Text("pid \(p.pid)")
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(palette.textTertiary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(String(format: "%.1f%%", p.cpuPercent))
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.cpuPercent > 50 ? palette.orange : palette.textPrimary)
                                        .frame(width: 74, alignment: .trailing)
                                    Text(formatBytes(p.memoryBytes))
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(palette.textSecondary)
                                        .frame(width: 92, alignment: .trailing)
                                }
                                .padding(.vertical, 5)
                                if index < store.processes.count - 1 {
                                    Rectangle().fill(palette.stroke.opacity(0.25)).frame(height: 0.5)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
