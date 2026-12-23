import SwiftUI
import AppKit

struct PowerView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.colorScheme) private var scheme
    @State private var power: PowerSettings?
    @State private var busy = false
    @State private var message = ""
    @State private var messageOK = true

    var body: some View {
        let palette = app.palette(for: scheme)
        let b = store.snapshot.battery
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                if b.present {
                    batteryRow(palette, battery: b)
                } else {
                    desktopNotice(palette)
                }
                powerSettingsCard(palette)
                if !b.present {
                    macBookInfoCard(palette)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear { reloadPower() }
    }

    private func reloadPower() {
        DispatchQueue.global(qos: .userInitiated).async {
            let settings = PowerSettingsReader.read()
            DispatchQueue.main.async { power = settings }
        }
    }

    private func macBookInfoCard(_ palette: Palette) -> some View {
        Card("MacBook 机型会显示什么", icon: "laptopcomputer") {
            VStack(alignment: .leading, spacing: 9) {
                macBookRow(palette, "电量与充电状态", "当前电量百分比、充电中 / 已接电源 / 放电中、预计充满或剩余使用时间")
                macBookRow(palette, "健康度", "当前最大容量与设计容量之比、循环次数、电池状态与电池温度")
                macBookRow(palette, "充放电功率", "电压 (V)、电流 (A) 与实时功率 (W)，数据来自 IOKit AppleSmartBattery")
                macBookRow(palette, "低电量模式", "与上方电源策略联动，通过 pmset -a lowpowermode 切换并回读校验")
                Text("以上字段只在检测到内置电池时出现；Mac mini / Mac Studio / iMac 等台式机型保持「不适用」，不以示例数据占位。")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func macBookRow(_ palette: Palette, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle().fill(palette.accent).frame(width: 5, height: 5).padding(.top, 5)
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .frame(width: 110, alignment: .leading)
            Text(detail)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - MacBook 电池

    private func batteryRow(_ palette: Palette, battery b: BatteryInfo) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Card("电池状态", icon: "battery.75percent") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center, spacing: 16) {
                        RingGauge(fraction: b.percentage / 100, color: b.percentage < 20 ? palette.red : palette.green,
                                  track: palette.stroke.opacity(0.55), size: 108, lineWidth: 9,
                                  value: String(format: "%.0f", b.percentage), unit: "%",
                                  caption: b.isCharging ? "充电中" : (b.isPluggedIn ? "外接电源" : "电池供电"))
                        VStack(alignment: .leading, spacing: 7) {
                            Pill(text: b.isCharging ? "正在充电" : (b.fullyCharged ? "已充满" : (b.isPluggedIn ? "已接电源" : "放电中")),
                                 color: b.isCharging ? palette.green : palette.accent, filled: true)
                            InfoRow(label: "电池状态", value: b.condition)
                            InfoRow(label: "预计时间", value: remainingText(b))
                        }
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.stroke.opacity(0.45))
                            Capsule().fill(b.percentage < 20 ? palette.red : palette.green)
                                .frame(width: max(2, geo.size.width * CGFloat(b.percentage / 100)))
                        }
                    }
                    .frame(height: 6)
                }
            }
            .frame(maxWidth: .infinity)

            Card("健康度", icon: "heart.text.square") {
                VStack(spacing: 9) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(b.healthPercent.map { String(format: "%.1f%%", $0) } ?? "不可用")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle((b.healthPercent ?? 100) >= 80 ? palette.green : palette.orange)
                            .monospacedDigit()
                        Text("最大容量 / 设计容量")
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                    }
                    InfoRow(label: "循环次数", value: "\(b.cycleCount) 次")
                    InfoRow(label: "设计容量", value: "\(b.designCapacity) mAh")
                    InfoRow(label: "当前最大容量", value: "\(b.maxCapacity) mAh")
                    InfoRow(label: "电池温度", value: formatTemperature(b.temperature, placeholder: "不可用"))
                }
            }
            .frame(maxWidth: .infinity)

            Card("充放电", icon: "bolt") {
                VStack(spacing: 9) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(String(format: "%.1f", b.powerWatts))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.orange)
                            .monospacedDigit()
                        Text("W")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                    }
                    InfoRow(label: "电压", value: String(format: "%.2f V", b.voltage))
                    InfoRow(label: "电流", value: String(format: "%.2f A", b.amperage))
                    InfoRow(label: "外接电源", value: b.isPluggedIn ? "已接通" : "未接通")
                    InfoRow(label: "充满状态", value: b.fullyCharged ? "已充满" : "未充满")
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 210)
    }

    private func remainingText(_ b: BatteryInfo) -> String {
        guard let minutes = b.minutesRemaining else { return b.fullyCharged ? "已充满" : "计算中" }
        if minutes >= 60 { return String(format: "%d 小时 %d 分", minutes / 60, minutes % 60) }
        return "\(minutes) 分钟"
    }

    private func desktopNotice(_ palette: Palette) -> some View {
        Card("内置电池", icon: "desktopcomputer") {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle")
                    .font(.system(size: 16))
                    .foregroundStyle(palette.accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text("本机未检测到内置电池")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("AppleSmartBattery 没有可用的容量与循环数据，当前机型为 Mac mini / 台式 Mac（或未安装电池）。MacBook Air / MacBook Pro 会自动显示电量、健康度、循环次数、充放电功率与电池温度，不会用示例数据占位。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Pill(text: "台式 Mac", color: palette.textSecondary)
            }
        }
    }

    // MARK: - 电源策略

    private func powerSettingsCard(_ palette: Palette) -> some View {
        Card("电源策略", icon: "power") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Toggle(isOn: Binding(get: { power?.lowPowerMode == true }, set: { newValue in
                        setLowPower(newValue)
                    })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("低电量模式")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.textPrimary)
                            Text(power?.lowPowerMode == nil ? "当前 pmset 未暴露 lowpowermode 键，此机型可能不支持" : "通过 pmset -a lowpowermode 切换，需要管理员授权")
                                .font(.system(size: 11))
                                .foregroundStyle(palette.textTertiary)
                        }
                    }
                    .toggleStyle(.switch)
                    .disabled(busy || power?.lowPowerMode == nil)
                    Spacer()
                    Button("打开系统设置 › 电池") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.battery") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
                }

                if !message.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: messageOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(messageOK ? palette.green : palette.orange)
                        Text(message)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(messageOK ? palette.textSecondary : palette.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(palette.cardRaised))
                }

                Divider().overlay(palette.stroke.opacity(0.5))

                HStack(alignment: .top, spacing: 28) {
                    timerColumn(palette, title: "空闲睡眠", minutes: power?.sleepMinutes)
                    timerColumn(palette, title: "显示器睡眠", minutes: power?.displaySleepMinutes)
                    timerColumn(palette, title: "磁盘睡眠", minutes: power?.diskSleepMinutes)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("配置来源")
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.textTertiary)
                        Text("pmset -g · 只读显示")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                    }
                }
                Text("修改睡眠计时器请前往系统设置或使用 pmset（需要管理员权限）；本页只读取当前生效值，不修改未授权的系统策略。")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func timerColumn(_ palette: Palette, title: String, minutes: Int?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(palette.textTertiary)
            Text(minutes.map { $0 <= 0 ? "从不" : "\($0) 分钟" } ?? "不可用")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.textPrimary)
        }
    }

    private func setLowPower(_ enabled: Bool) {
        busy = true
        message = ""
        DispatchQueue.global(qos: .userInitiated).async {
            let result = PrivilegedHelper.setLowPowerMode(enabled)
            DispatchQueue.main.async {
                busy = false
                switch result {
                case .success(let text):
                    messageOK = text.hasPrefix("OK")
                    message = text
                case .failure(let error):
                    messageOK = false
                    message = error
                }
                reloadPower()
            }
        }
    }
}
