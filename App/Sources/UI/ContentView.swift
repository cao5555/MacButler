import SwiftUI

enum Page: String, CaseIterable, Identifiable {
    case overview, monitor, diagnostics, thermal, power, diskHealth, cleanup, apps, network, screenTest, menubar, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "系统概览"
        case .monitor: return "实时监控"
        case .diagnostics: return "系统诊断"
        case .thermal: return "风扇与散热"
        case .power: return "电池与电源"
        case .diskHealth: return "硬盘健康"
        case .cleanup: return "存储清理"
        case .apps: return "应用管理"
        case .network: return "网络工具"
        case .screenTest: return "屏幕检测"
        case .menubar: return "菜单栏面板"
        case .settings: return "设置"
        }
    }

    var subtitle: String {
        switch self {
        case .overview: return "Apple Silicon 整机状态与能力边界"
        case .monitor: return "温度、负载、内存与网络趋势，以及进程排行"
        case .diagnostics: return "只读检查采集通道并导出诊断包"
        case .thermal: return "AppleSMC 温度簇与风扇控制"
        case .power: return "MacBook 电池健康与电源策略"
        case .diskHealth: return "SMART 健康状态、温度、寿命消耗与累计读写量"
        case .cleanup: return "扫描用户级缓存与日志，移入废纸篓"
        case .apps: return "按体积查看、定位与卸载应用程序"
        case .network: return "实时网速、带宽测速与逐项网络诊断"
        case .screenTest: return "全屏纯色坏点、漏光与残影检查（含黑、白）"
        case .menubar: return "常驻菜单栏的实时读数与快捷操作"
        case .settings: return "外观、采样、告警与启动项"
        }
    }

    var icon: String {
        switch self {
        case .overview: return "rectangle.3.group"
        case .monitor: return "waveform.path.ecg"
        case .diagnostics: return "stethoscope"
        case .thermal: return "fanblades"
        case .power: return "battery.75percent"
        case .diskHealth: return "internaldrive"
        case .cleanup: return "trash"
        case .apps: return "square.grid.2x2"
        case .network: return "network"
        case .screenTest: return "display"
        case .menubar: return "menubar.rectangle"
        case .settings: return "gearshape"
        }
    }

    static let groups: [(name: String, pages: [Page])] = [
        ("监控", [.overview, .monitor, .diagnostics]),
        ("调节", [.thermal, .power]),
        ("维护", [.diskHealth, .cleanup, .apps, .network]),
        ("系统", [.screenTest, .menubar, .settings])
    ]
}

struct ContentView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @ObservedObject var diskStore: DiskHealthStore
    @Environment(\.colorScheme) private var scheme
    @State private var page: Page = Page(rawValue: ProcessInfo.processInfo.environment["MACBUTLER_PAGE"] ?? "") ?? .overview

    private var effectiveScheme: ColorScheme {
        switch app.appearance {
        case .dark: return .dark
        case .light: return .light
        case .system: return scheme
        }
    }

    var body: some View {
        let palette = app.palette(for: effectiveScheme)
        HStack(spacing: 0) {
            SidebarView(app: app, store: store, page: $page, palette: palette)
                .frame(width: 210)
            Rectangle()
                .fill(palette.stroke.opacity(0.6))
                .frame(width: 1)
            VStack(spacing: 0) {
                header(palette)
                Rectangle().fill(palette.stroke.opacity(0.5)).frame(height: 1)
                pageContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(palette.background)
            }
        }
        .background(palette.background)
        .frame(minWidth: 1080, minHeight: 720)
        .environment(\.palette, palette)
        .preferredColorScheme(app.appearance.colorScheme)
        .onChange(of: app.sampleInterval) { newValue in
            store.updateInterval(newValue)
        }
    }

    @ViewBuilder
    private func header(_ palette: Palette) -> some View {
        let alert = store.snapshot.temps.cpuPeak.map { $0 >= app.tempThreshold } ?? false
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(page.title)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                Text(page.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textTertiary)
            }
            Spacer(minLength: 8)
            if alert {
                Pill(text: String(format: "温度超过 %.0f°C", app.tempThreshold), color: palette.red, filled: true)
            }
            HStack(spacing: 6) {
                Circle().fill(alert ? palette.orange : palette.green).frame(width: 6, height: 6)
                Text(String(format: "采样正常 · %.1fs", app.sampleInterval))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(palette.card).overlay(Capsule().stroke(palette.stroke, lineWidth: 1)))

            Button {
                store.refreshNow()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
            .help("立即刷新")
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .background(palette.background.opacity(0.6))
    }

    @ViewBuilder
    private var pageContent: some View {
        switch page {
        case .overview: OverviewView(app: app, store: store, diskStore: diskStore)
        case .monitor: MonitorView(app: app, store: store)
        case .diagnostics: DiagnosticsView(app: app, store: store, diskStore: diskStore)
        case .thermal: ThermalView(app: app, store: store)
        case .power: PowerView(app: app, store: store)
        case .diskHealth: DiskHealthView(app: app, diskStore: diskStore)
        case .cleanup: CleanupView(app: app)
        case .apps: AppsView(app: app)
        case .network: NetworkView(app: app, store: store)
        case .screenTest: ScreenTestView()
        case .menubar: MenuBarPanelView(app: app, store: store)
        case .settings: SettingsView(app: app, store: store)
        }
    }
}

struct SidebarView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Binding var page: Page
    let palette: Palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(colors: [palette.accent, palette.accent.opacity(0.55)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 30, height: 30)
                    Image(systemName: "gauge.with.dots.needle.67percent")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.white)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Mac管家")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                    Text("Apple Silicon · 3.2.0")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(palette.textTertiary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 14)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Page.groups, id: \.name) { group in
                        Text(group.name)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(palette.textTertiary)
                            .padding(.leading, 16)
                            .padding(.top, 10)
                            .padding(.bottom, 4)
                        ForEach(group.pages) { item in
                            SidebarRow(item: item, selected: page == item, palette: palette) {
                                page = item
                            }
                        }
                    }
                }
                .padding(.bottom, 12)
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Circle().fill(palette.green).frame(width: 6, height: 6)
                    Text("arm64 原生运行")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                }
                Text("\(store.hardware.chip) · \(store.hardware.clusterSummary)")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
                Text("macOS \(store.hardware.osVersion) · 无 x86 组件")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Rectangle()
                    .fill(palette.stroke.opacity(0.25))
            )
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(palette.sidebar)
    }
}

private struct SidebarRow: View {
    let item: Page
    let selected: Bool
    let palette: Palette
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: item.icon)
                    .font(.system(size: 12, weight: .medium))
                    .frame(width: 18)
                    .foregroundStyle(selected ? palette.accent : palette.textSecondary)
                Text(item.title)
                    .font(.system(size: 12.5, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? palette.textPrimary : palette.textSecondary)
                Spacer(minLength: 0)
                if selected {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(palette.accent)
                        .frame(width: 3, height: 14)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? palette.accentSoft : (hovering ? palette.cardRaised : Color.clear))
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .onHover { hovering = $0 }
    }
}
