import SwiftUI
import AppKit

struct DiagnosticsView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @ObservedObject var diskStore: DiskHealthStore
    @Environment(\.colorScheme) private var scheme
    @State private var power: PowerSettings?
    @State private var message = ""

    var body: some View {
        let palette = app.palette(for: scheme)
        let s = store.snapshot
        let hw = store.hardware
        let summary = SystemDiagnostics.summaryText(hardware: hw, snapshot: s, power: power ?? PowerSettingsReader.read(), disks: diskStore.disks)
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Card("采集通道", icon: "stethoscope") {
                    VStack(alignment: .leading, spacing: 8) {
                        channelRow(palette, "AppleSMC 服务", ok: SMCEndpoint.shared.isOpen,
                                   detail: SMCEndpoint.shared.isOpen ? "已打开 · 只读键值正常" : (SMCEndpoint.shared.openError ?? "不可用"))
                        channelRow(palette, "温度簇", ok: !s.temps.clusters.isEmpty,
                                   detail: s.temps.clusters.isEmpty ? "未枚举到浮点温度键" : s.temps.clusters.map { "\($0.name) \($0.sensorCount) 路" }.joined(separator: " · "))
                        channelRow(palette, "风扇通道", ok: true,
                                   detail: s.fans.isEmpty ? "无风扇（被动散热机型）" : "检测到 \(s.fans.count) 路风扇 · F0Ac/F0Mn/F0Mx/F0Tg 可读")
                        channelRow(palette, "GPU IOAccelerator", ok: s.gpu != nil,
                                   detail: s.gpu.map { "\($0.name) · 使用率 \(formatPercent($0.utilization))" } ?? "未返回性能统计")
                        channelRow(palette, "AppleSmartBattery", ok: s.battery.present,
                                   detail: s.battery.present ? "电量 \(formatPercent(s.battery.percentage)) · 循环 \(s.battery.cycleCount) 次" : "无内置电池（台式机型正常现象）")
                        channelRow(palette, "硬盘 SMART", ok: diskStore.disks.contains(where: { $0.smartAvailable }),
                                   detail: diskStore.disks.isEmpty ? "尚未读取到物理磁盘" : diskStore.disks.map { d in
                                       d.smartAvailable ? "\(d.device) \(d.model) \(d.smartStatusRaw)" : "\(d.device) \(d.model) SMART 不可用"
                                   }.joined(separator: " · "))
                        channelRow(palette, "pmset 电源策略", ok: power?.lowPowerMode != nil,
                                   detail: power?.lowPowerMode == nil ? "lowpowermode 键不可用" : "低电量模式 \(power?.lowPowerMode == true ? "开" : "关") · 睡眠 \(power?.sleepMinutes ?? 0) 分钟")
                        channelRow(palette, "host_processor_info / host_statistics64", ok: !s.perCoreLoad.isEmpty,
                                   detail: "\(s.perCoreLoad.count) 线程负载与内存统计正常")
                    }
                }

                Card("诊断摘要", icon: "doc.text") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            Button("导出 JSON 诊断包") {
                                exportReport()
                            }
                            .buttonStyle(PrimaryButtonStyle(color: palette.accent))
                            Button("复制摘要") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(summary, forType: .string)
                                message = "诊断摘要已复制到剪贴板。"
                            }
                            .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke))
                            Spacer()
                            if !message.isEmpty {
                                Text(message)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(palette.textSecondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                        }
                        Text("诊断包含硬件摘要、通道状态、各温度簇读数、风扇键值与全部浮点 SMC 传感器快照，不包含序列号与个人文件信息，便于反馈机型适配问题。")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView(.vertical, showsIndicators: true) {
                            Text(summary)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundStyle(palette.textPrimary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(palette.cardRaised)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.stroke, lineWidth: 1)))
                        }
                        .frame(minHeight: 220)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear { reloadPower() }
    }

    private func channelRow(_ palette: Palette, _ title: String, ok: Bool, detail: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: ok ? "checkmark.circle.fill" : "minus.circle")
                .font(.system(size: 12))
                .foregroundStyle(ok ? palette.green : palette.textTertiary)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Text(detail)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private func reloadPower() {
        DispatchQueue.global(qos: .userInitiated).async {
            let settings = PowerSettingsReader.read()
            DispatchQueue.main.async { power = settings }
        }
    }

    private func exportReport() {
        let currentPower = power ?? PowerSettingsReader.read()
        if let url = SystemDiagnostics.exportJSON(hardware: store.hardware, snapshot: store.snapshot, power: currentPower, disks: diskStore.disks) {
            message = "已导出到 \(url.lastPathComponent)"
        } else {
            message = "已取消导出"
        }
    }
}
