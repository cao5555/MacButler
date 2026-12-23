import SwiftUI

struct SettingsView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.colorScheme) private var scheme

    private let intervals: [Double] = [0.5, 1.0, 2.0, 5.0]

    var body: some View {
        let palette = app.palette(for: scheme)
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    Card("外观", icon: "paintpalette") {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("主题外观")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.textSecondary)
                            HStack(spacing: 8) {
                                ForEach(AppearanceChoice.allCases) { choice in
                                    choiceButton(palette, title: choice.label,
                                                 icon: choice == .dark ? "moon.fill" : (choice == .light ? "sun.max.fill" : "circle.lefthalf.filled"),
                                                 selected: app.appearance == choice) {
                                        app.appearance = choice
                                    }
                                }
                            }
                            Text("强调色")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.textSecondary)
                            HStack(spacing: 8) {
                                ForEach(AccentChoice.allCases) { choice in
                                    Button {
                                        app.accent = choice
                                    } label: {
                                        HStack(spacing: 6) {
                                            Circle().fill(scheme == .dark ? choice.darkColor : choice.lightColor)
                                                .frame(width: 10, height: 10)
                                            Text(choice.label)
                                                .font(.system(size: 11.5, weight: .medium))
                                                .foregroundStyle(app.accent == choice ? palette.textPrimary : palette.textSecondary)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(app.accent == choice ? palette.accentSoft : palette.cardRaised)
                                                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(app.accent == choice ? palette.accent.opacity(0.7) : palette.stroke, lineWidth: 1))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)

                    Card("采样与告警", icon: "timer") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("采样间隔")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.textSecondary)
                            HStack(spacing: 8) {
                                ForEach(intervals, id: \.self) { value in
                                    Button(String(format: value < 1 ? "%.1fs" : "%.0fs", value)) {
                                        app.sampleInterval = value
                                    }
                                    .buttonStyle(SecondaryButtonStyle(
                                        textColor: abs(app.sampleInterval - value) < 0.01 ? palette.accent : palette.textSecondary,
                                        borderColor: abs(app.sampleInterval - value) < 0.01 ? palette.accent : palette.stroke,
                                        compact: true))
                                }
                            }
                            HStack {
                                Text("高温告警阈值")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(palette.textSecondary)
                                Spacer()
                                Text(String(format: "%.0f°C", app.tempThreshold))
                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.orange)
                            }
                            Slider(value: $app.tempThreshold, in: 70...105, step: 1)
                                .tint(palette.orange)
                            Text("当 CPU 温度簇峰值达到阈值时，页头会显示红色告警徽标（不做系统通知打扰）。当前峰值 \(formatTemperature(store.snapshot.temps.cpuPeak))。")
                                .font(.system(size: 10.5))
                                .foregroundStyle(palette.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                            Divider().overlay(palette.stroke.opacity(0.5))
                            Toggle(isOn: $app.launchAtLogin) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("登录时自动启动")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(palette.textPrimary)
                                    Text("使用系统登录项注册；未签名应用首次注册可能需要到「系统设置 › 通用 › 登录项」允许。")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(palette.textTertiary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .toggleStyle(.switch)
                            .tint(palette.accent)
                            if let msg = app.launchAtLoginMessage {
                                Text(msg)
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textSecondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(minHeight: 300)

                Card("关于本版本", icon: "info.circle") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(LinearGradient(colors: [palette.accent, palette.accent.opacity(0.55)],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 38, height: 38)
                                Image(systemName: "gauge.with.dots.needle.67percent")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Mac管家 MacButler · Apple Silicon arm64 版")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("版本 3.1.0-arm64 · 构建 301 · 仅 arm64 原生（不再包含 x86_64 切片）")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer()
                            Pill(text: "arm64 原生", color: palette.green, filled: true)
                        }
                        Divider().overlay(palette.stroke.opacity(0.5))
                        HStack(alignment: .top, spacing: 24) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("保留的通用能力")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.green)
                                Text("系统概览、实时监控（温度/负载/内存/网络/进程）、诊断导出、清理缓存、应用管理、网络测速与诊断、菜单栏面板、设置。")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("移除的 x86 / 黑苹果专属")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.red)
                                Text("AlienFX 灯效、EC 五档曲线与机型档案、NullMoth/WhateverXe 驱动更新、NootedRed/NootRX、OpenCore EFI 备份、高级修复项、手机互联、x86_64 构建。")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("为 Apple Silicon / MacBook 新增")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.accent)
                                Text("AppleSMC 温度簇（P核/E核/GPU/机身）、管理员授权风扇调速与回读校验、电池健康与充放电（MacBook）、低电量模式切换、统一内存 GPU 占用、被动散热机型适配。")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
    }

    private func choiceButton(_ palette: Palette, title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 11, weight: .medium))
                Text(title).font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(selected ? Color.white : palette.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? palette.accent : palette.cardRaised)
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(selected ? Color.clear : palette.stroke, lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
    }
}
