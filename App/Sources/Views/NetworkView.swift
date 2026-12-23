import SwiftUI

struct NetworkView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore
    @Environment(\.colorScheme) private var scheme
    @State private var publicIP: String?
    @State private var testing = false
    @State private var speed: SpeedResult?
    @State private var speedMessage = ""
    @State private var diagnosing = false
    @State private var diagnostics: [NetDiagItem] = []

    var body: some View {
        let palette = app.palette(for: scheme)
        let s = store.snapshot
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    liveCard(palette, snapshot: s).frame(maxWidth: .infinity)
                    infoCard(palette, snapshot: s).frame(width: 380)
                }
                .frame(height: 210)
                HStack(alignment: .top, spacing: 14) {
                    speedCard(palette).frame(maxWidth: .infinity)
                    diagCard(palette).frame(maxWidth: .infinity)
                }
                .frame(minHeight: 290)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .task {
            publicIP = await NetworkTool.publicIP()
        }
    }

    private func liveCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        let downHistory = store.history.map { Optional($0.downBps / 1_048_576.0) }
        let maxDown = max(1.0, downHistory.compactMap { $0 }.max() ?? 1.0)
        return Card("实时网速", icon: "speedometer") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 26) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.down").font(.system(size: 10, weight: .bold)).foregroundStyle(palette.green)
                            Text("下行").font(.system(size: 11)).foregroundStyle(palette.textTertiary)
                        }
                        Text(formatRate(snapshot.net.downloadBps))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.green)
                            .monospacedDigit()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.up").font(.system(size: 10, weight: .bold)).foregroundStyle(palette.orange)
                            Text("上行").font(.system(size: 11)).foregroundStyle(palette.textTertiary)
                        }
                        Text(formatRate(snapshot.net.uploadBps))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.orange)
                            .monospacedDigit()
                    }
                    Spacer()
                }
                Sparkline(values: downHistory, color: palette.green, fixedMin: 0, fixedMax: maxDown * 1.1,
                          gridLines: 3, gridColor: palette.stroke.opacity(0.45))
                    .frame(height: 62)
                Text("曲线为下行速率（\(String(format: "%.1f", maxDown)) MB/s 量程）· 来自 getifaddrs 网卡字节计数差分")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textTertiary)
            }
        }
    }

    private func infoCard(_ palette: Palette, snapshot: SensorSnapshot) -> some View {
        Card("连接信息", icon: "network") {
            VStack(spacing: 9) {
                InfoRow(label: "活动接口", value: snapshot.net.interfaceName)
                InfoRow(label: "本机 IPv4", value: snapshot.net.ipv4)
                InfoRow(label: "公网出口 IP", value: publicIP ?? "获取中…")
                InfoRow(label: "累计下载", value: formatBytes(snapshot.net.totalDownloaded))
                InfoRow(label: "累计上传", value: formatBytes(snapshot.net.totalUploaded))
                InfoRow(label: "测速节点", value: "speed.cloudflare.com")
            }
        }
    }

    private func speedCard(_ palette: Palette) -> some View {
        Card("带宽测速", icon: "gauge.with.dots.needle.67percent") {
            VStack(alignment: .leading, spacing: 11) {
                Text("通过 Cloudflare 测速端点下载 25 MB、上传 3 MB 并测量 4 次延迟；消耗约 28 MB 流量。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button(testing ? "测速中…" : "开始测速") { runSpeedTest() }
                        .buttonStyle(PrimaryButtonStyle(color: palette.accent))
                        .disabled(testing)
                    if testing { ProgressView().controlSize(.small) }
                    Spacer()
                }
                if let result = speed {
                    if result.ok {
                        HStack(spacing: 22) {
                            speedStat(palette, "下载", formatSpeed(result.downloadMbps), palette.green)
                            speedStat(palette, "上传", result.uploadMbps.map { formatSpeed($0) } ?? "不可用", palette.orange)
                            speedStat(palette, "延迟", result.latencyMs.map { String(format: "%.0f ms", $0) } ?? "不可用", palette.cyan)
                        }
                        Text(result.detail)
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.textTertiary)
                    } else {
                        Text(result.detail)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.orange)
                    }
                } else if !speedMessage.isEmpty {
                    Text(speedMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.orange)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func speedStat(_ palette: Palette, _ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(palette.textTertiary)
            Text(value)
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .monospacedDigit()
        }
    }

    private func diagCard(_ palette: Palette) -> some View {
        Card("网络诊断", icon: "stethoscope") {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    Button(diagnosing ? "诊断中…" : "开始诊断") { runDiagnose() }
                        .buttonStyle(PrimaryButtonStyle(color: palette.accent))
                        .disabled(diagnosing)
                    if diagnosing { ProgressView().controlSize(.small) }
                    Spacer()
                }
                if diagnostics.isEmpty {
                    Text("逐项检查默认路由、DNS、网关延迟、国内/国际连通性、HTTPS 与公网出口。只读探测，不修改任何网络配置。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 7) {
                            ForEach(diagnostics) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: item.ok ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(item.ok ? palette.green : palette.orange)
                                        .padding(.top, 1)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.title)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(palette.textPrimary)
                                        Text(item.detail)
                                            .font(.system(size: 10.5, design: .monospaced))
                                            .foregroundStyle(palette.textTertiary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func runSpeedTest() {
        testing = true
        speedMessage = ""
        Task {
            let result = await NetworkTool.speedTest()
            await MainActor.run {
                speed = result
                testing = false
            }
        }
    }

    private func runDiagnose() {
        diagnosing = true
        Task {
            let items = await NetworkTool.diagnose()
            await MainActor.run {
                diagnostics = items
                diagnosing = false
            }
        }
    }
}
