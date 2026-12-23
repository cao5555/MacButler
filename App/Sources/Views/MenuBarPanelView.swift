import SwiftUI

struct MenuBarPanelView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = app.palette(for: scheme)
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Card("菜单栏预览", icon: "menubar.rectangle") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            Image(systemName: "apple.logo").font(.system(size: 13))
                            Text("Mac管家").font(.system(size: 13, weight: .bold))
                            Spacer()
                            Image(systemName: "wifi").font(.system(size: 12))
                            Image(systemName: "battery.75").font(.system(size: 13))
                            if app.menuBarEnabled {
                                HStack(spacing: 5) {
                                    Image(systemName: "gauge.with.dots.needle.67percent").font(.system(size: 12, weight: .semibold))
                                    Text(menuBarTitle(snapshot: store.snapshot, settings: app))
                                        .font(.system(size: 12, weight: .medium))
                                        .monospacedDigit()
                                }
                                .foregroundStyle(palette.accent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(RoundedRectangle(cornerRadius: 6).fill(palette.accentSoft))
                            }
                            Image(systemName: "switch.2").font(.system(size: 12))
                            Text("周三 09:41").font(.system(size: 12))
                        }
                        .foregroundStyle(palette.textPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(palette.cardRaised)
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(palette.stroke, lineWidth: 1))
                        )
                        Text(app.menuBarEnabled ? "菜单栏当前显示：CPU 温度、风扇转速、负载与网速中已勾选的项目；点击图标展开实时读数与风扇预设菜单。" : "菜单栏常驻已关闭，开启后才会在屏幕右上角显示实时读数。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(alignment: .top, spacing: 14) {
                    Card("显示项", icon: "slider.horizontal.3") {
                        VStack(alignment: .leading, spacing: 10) {
                            Toggle("启用菜单栏常驻", isOn: $app.menuBarEnabled)
                                .toggleStyle(.switch)
                                .tint(palette.accent)
                            Text("关闭后菜单栏图标隐藏，主窗口与后台采样不受影响。")
                                .font(.system(size: 10.5))
                                .foregroundStyle(palette.textTertiary)
                            Divider().overlay(palette.stroke.opacity(0.5))
                            toggleRow(palette, "CPU 温度", detail: "取性能核温度簇均值", isOn: $app.menuBarShowTemp)
                            toggleRow(palette, "风扇转速", detail: "第一路风扇实际转速；无风扇机型显示「无风扇」", isOn: $app.menuBarShowFan)
                            toggleRow(palette, "CPU 负载", detail: "全部核心总负载百分比", isOn: $app.menuBarShowLoad)
                            toggleRow(palette, "实时网速", detail: "当前下行速率（自动换单位）", isOn: $app.menuBarShowNet)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    Card("快捷操作", icon: "bolt.horizontal") {
                        VStack(alignment: .leading, spacing: 8) {
                            bullet(palette, "查看 CPU / GPU / 内存 / 风扇 / 网络实时读数")
                            bullet(palette, "一键切换风扇预设：自动、均衡 35%、性能 70%、全速")
                            bullet(palette, "风扇写入会弹出系统管理员授权提示，并在菜单内显示回读结果")
                            bullet(palette, "打开主窗口或直接退出应用")
                            bullet(palette, "采样间隔与主窗口共享同一数据源，不重复采集")
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(minHeight: 250)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
    }

    private func toggleRow(_ palette: Palette, _ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(palette.textPrimary)
                Text(detail)
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textTertiary)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .labelsHidden()
                .tint(palette.accent)
                .disabled(!app.menuBarEnabled)
        }
    }

    private func bullet(_ palette: Palette, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Circle().fill(palette.accent).frame(width: 4, height: 4).padding(.top, 5)
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
