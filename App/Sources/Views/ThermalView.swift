import SwiftUI

struct ThermalView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.colorScheme) private var scheme
    @State private var targets: [Int: Double] = [:]
    @State private var busy = false
    @State private var statusText = ""
    @State private var statusOK = true

    var body: some View {
        let palette = app.palette(for: scheme)
        let s = store.snapshot
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    fanControlCard(palette, snapshot: s)
                        .frame(width: 430)
                    temperatureCard(palette, snapshot: s)
                        .frame(maxWidth: .infinity)
                }
                .frame(minHeight: 300)
                noteCard(palette)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear { syncTargets() }
        .onChange(of: store.snapshot.fans) { _ in syncTargets() }
    }

    private func syncTargets() {
        for fan in store.snapshot.fans where targets[fan.index] == nil {
            targets[fan.index] = fan.targetRPM
        }
}


    // MARK: - 风扇控制

    private func fanControlCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        Card("风扇控制", icon: "fanblades") {
            if snapshot.fans.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "leaf.fill").foregroundStyle(palette.green)
                        Text("本机采用被动散热，未检测到风扇通道")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                    }
                    Text("AppleSMC 中没有 F0Ac / F0Tg 键（MacBook Air 等无风扇机型）。温度簇与热压力仍会正常采集，本页不需要也不提供转速调节。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(snapshot.fans) { fan in
                        fanBlock(palette, fan: fan)
                    }
                    if !statusText.isEmpty {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: statusOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(statusOK ? palette.green : palette.orange)
                            Text(statusText)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundStyle(statusOK ? palette.textSecondary : palette.orange)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(palette.cardRaised))
                    }
                }
            }
        }
    }

    private func fanBlock(_ palette: Palette, fan: FanInfo) -> some View {
        let target = targets[fan.index] ?? fan.targetRPM
        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 14) {
                RingGauge(fraction: fan.maxRPM > fan.minRPM ? (fan.actualRPM - fan.minRPM) / (fan.maxRPM - fan.minRPM) : 0,
                          color: fan.isManual ? palette.orange : palette.cyan, track: palette.stroke.opacity(0.55),
                          size: 92, lineWidth: 8,
                          value: String(format: "%.0f", fan.actualRPM), unit: "rpm", caption: fan.name)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Pill(text: fan.isManual ? "手动调速" : "系统自动", color: fan.isManual ? palette.orange : palette.green)
                        Pill(text: String(format: "%.0f–%.0f rpm", fan.minRPM, fan.maxRPM), color: palette.textSecondary)
                    }
                    InfoRow(label: "当前目标", value: String(format: "%.0f rpm", fan.targetRPM))
                    InfoRow(label: "当前实际", value: String(format: "%.0f rpm", fan.actualRPM))
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("目标转速")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text(String(format: "%.0f rpm", target))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.textPrimary)
                }
                Slider(value: Binding(get: { target }, set: { targets[fan.index] = $0 }),
                       in: fan.minRPM...max(fan.minRPM + 1, fan.maxRPM), step: 50)
                    .tint(palette.accent)
                    .disabled(busy)
                HStack(spacing: 6) {
                    presetButton(palette, "静音", fan: fan, rpm: fan.minRPM)
                    presetButton(palette, "均衡", fan: fan, rpm: fan.minRPM + (fan.maxRPM - fan.minRPM) * 0.35)
                    presetButton(palette, "性能", fan: fan, rpm: fan.minRPM + (fan.maxRPM - fan.minRPM) * 0.7)
                    presetButton(palette, "全速", fan: fan, rpm: fan.maxRPM)
                }
                HStack(spacing: 8) {
                    Button(busy ? "正在请求管理员授权…" : "应用目标转速") {
                        applyFan(fan)
                    }
                    .buttonStyle(PrimaryButtonStyle(color: palette.accent, compact: true))
                    .disabled(busy)
                    Button("恢复自动") {
                        resetFan(fan)
                    }
                    .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
                    .disabled(busy || fan.isAtMinimum)
                    Spacer()
                }
            }
        }
    }

    private func presetButton(_ palette: Palette, _ title: String, fan: FanInfo, rpm: Double) -> some View {
        let clamped = min(fan.maxRPM, max(fan.minRPM, rpm))
        let selected = abs((targets[fan.index] ?? fan.targetRPM) - clamped) < 30
        return Button {
            targets[fan.index] = clamped
        } label: {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(selected ? palette.accent : palette.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(selected ? palette.accentSoft : palette.cardRaised)
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(selected ? palette.accent.opacity(0.5) : palette.stroke, lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    private func applyFan(_ fan: FanInfo) {
        let rpm = targets[fan.index] ?? fan.targetRPM
        busy = true
        statusText = ""
        DispatchQueue.global(qos: .userInitiated).async {
            let result = PrivilegedHelper.setFan(index: fan.index, rpm: rpm)
            DispatchQueue.main.async {
                busy = false
                switch result {
                case .success(let message):
                    statusOK = message.hasPrefix("OK")
                    statusText = message
                    store.refreshNow()
                case .failure(let error):
                    statusOK = false
                    statusText = error
                }
            }
        }
    }

    private func resetFan(_ fan: FanInfo) {
        busy = true
        statusText = ""
        DispatchQueue.global(qos: .userInitiated).async {
            let result = PrivilegedHelper.resetFanAuto(index: fan.index)
            DispatchQueue.main.async {
                busy = false
                targets[fan.index] = fan.minRPM
                switch result {
                case .success(let message):
                    statusOK = message.hasPrefix("OK")
                    statusText = message
                    store.refreshNow()
                case .failure(let error):
                    statusOK = false
                    statusText = error
                }
            }
        }
    }

    // MARK: - 温度簇

    private func temperatureCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        Card("AppleSMC 温度簇", icon: "thermometer.medium") {
            if snapshot.temps.clusters.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(palette.orange)
                    Text("未读取到温度传感器（AppleSMC 通道不可用）")
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.textSecondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 11) {
                    ForEach(snapshot.temps.clusters) { cluster in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(cluster.name)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("\(cluster.sensorCount) 路 SMC 传感器")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(palette.textTertiary)
                                Spacer()
                                Text(String(format: "%.1f°C", cluster.average))
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(colorFor(cluster.average, palette))
                                    .monospacedDigit()
                                Text(String(format: "峰值 %.1f", cluster.peak))
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(palette.textTertiary)
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(palette.stroke.opacity(0.45))
                                    Capsule().fill(colorFor(cluster.average, palette))
                                        .frame(width: max(2, geo.size.width * CGFloat(min(1, max(0, cluster.average / 110.0)))))
                                }
                            }
                            .frame(height: 5)
                        }
                    }
                    Divider().overlay(palette.stroke.opacity(0.5))
                    HStack {
                        Text("热压力状态")
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Pill(text: snapshot.thermalState.label,
                             color: snapshot.thermalState == .nominal ? palette.green : palette.orange)
                    }
                    Text("SMC 键值前缀归类：Tp = 性能核，Ts = 能效核，Tg = GPU，TH = 机身与 SSD，TB = 电池，TW = 无线与环境；均值与峰值均来自真实读数。")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func colorFor(_ temp: Double, _ palette: Palette) -> Color {
        if temp >= 95 { return palette.red }
        if temp >= 80 { return palette.orange }
        if temp >= 65 { return palette.cyan }
        return palette.green
    }

    private func noteCard(_ palette: Palette) -> some View {
        Card("读写边界与安全说明", icon: "lock.shield") {
            VStack(alignment: .leading, spacing: 6) {
                Text("· 温度与转速读取不需要管理员权限，全部来自 AppleSMC 真实键值（Tp* 性能核、Ts* 能效核、Tg* GPU、TH* 机身/SSD）。")
                Text("· 写入风扇目标（F0Tg）需要管理员授权：应用会拉起系统授权对话框，以 root 身份调用内置 --helper 子命令，写入后延时回读校验。")
                Text("· 若回读转速与目标不一致（系统温控守护接管），助手会自动把目标交还最低档并在界面提示，不显示假成功。")
                Text("· 本页不包含原 x86 版的 AlienFX 灯效、EC 五档曲线与黑苹果机型档案；Apple Silicon 只保留标准 AppleSMC 通道。")
            }
            .font(.system(size: 11.5))
            .foregroundStyle(palette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
