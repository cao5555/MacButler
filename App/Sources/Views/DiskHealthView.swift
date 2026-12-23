import SwiftUI
import AppKit

struct DiskHealthView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var diskStore: DiskHealthStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = app.palette(for: scheme)
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                if diskStore.disks.isEmpty {
                    if diskStore.hasLoaded {
                        emptyCard(palette)
                    } else {
                        loadingCard(palette)
                    }
                } else {
                    summaryHeader(palette)
                    ForEach(diskStore.disks) { disk in
                        diskCard(palette, disk: disk)
                    }
                }
                if diskStore.smartctlAvailable == false {
                    installHintCard(palette)
                }
                noteCard(palette)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear {
            if !diskStore.hasLoaded { diskStore.refresh() }
        }
    }

    // MARK: - 顶部总览

    private func summaryHeader(_ palette: Palette) -> some View {
        let disks = diskStore.disks
        let good = disks.filter { $0.level == .good }.count
        let risk = disks.filter { $0.level == .risk }.count
        let caution = disks.filter { $0.level == .caution }.count
        let unknown = disks.filter { $0.level == .unknown }.count
        let title: String
        let color: Color
        if risk > 0 {
            title = "发现 \(risk) 块磁盘存在健康风险"
            color = palette.red
        } else if caution > 0 {
            title = "\(caution) 块磁盘需要关注"
            color = palette.orange
        } else if good == disks.count {
            title = "全部 \(disks.count) 块磁盘 SMART 状态良好"
            color = palette.green
        } else {
            title = "\(good) 块正常 · \(unknown) 块 SMART 不可用"
            color = palette.accent
        }
        let stamp: String = {
            guard let date = diskStore.lastUpdated else { return "尚未刷新" }
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm:ss"
            return "最近更新 \(formatter.string(from: date)) · 每 60 秒自动刷新"
        }()
        return Card {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(color.opacity(0.16))
                        .frame(width: 42, height: 42)
                    Image(systemName: risk > 0 ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(color)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                    Text("数据来源：\(smartctlLabel()) · \(stamp)")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if diskStore.isLoading {
                    ProgressView().controlSize(.small)
                }
                Button("刷新") { diskStore.refresh() }
                    .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
                    .disabled(diskStore.isLoading)
                Button("打开磁盘工具") { openDiskUtility() }
                    .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
            }
        }
    }

    private func smartctlLabel() -> String {
        if let path = DiskHealthReader.smartctlPath() {
            return (path as NSString).lastPathComponent + " " + (path.contains("homebrew") || path.contains("local") ? "smartmontools" : "")
        }
        return "diskutil（未检测到 smartctl）"
    }

    private func openDiskUtility() {
        let url = URL(fileURLWithPath: "/System/Applications/Utilities/Disk Utility.app")
        if FileManager.default.fileExists(atPath: url.path) {
            NSWorkspace.shared.open(url)
        } else {
            NSWorkspace.shared.launchApplication("Disk Utility")
        }
    }

    // MARK: - 单块磁盘

    private func diskCard(_ palette: Palette, disk: DiskHealthInfo) -> some View {
        let levelColor = color(for: disk.level, palette: palette)
        return Card {
            VStack(alignment: .leading, spacing: 13) {
                diskHeader(palette, disk: disk, levelColor: levelColor)
                if disk.smartAvailable {
                    smartSection(palette, disk: disk, levelColor: levelColor)
                } else {
                    fallbackSection(palette, disk: disk)
                }
                Divider().overlay(palette.stroke.opacity(0.45))
                footerLine(palette, disk: disk)
            }
        }
    }

    private func diskHeader(_ palette: Palette, disk: DiskHealthInfo, levelColor: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(palette.accentSoft)
                    .frame(width: 38, height: 38)
                Image(systemName: disk.isInternal ? "internaldrive.fill" : "externaldrive.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(palette.accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(disk.model)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                Text("\(disk.device) · \(disk.kindLabel) · \(formatBytes(disk.capacityBytes))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Pill(text: disk.locationLabel, color: palette.textSecondary)
            if disk.isSolidState {
                Pill(text: "固态", color: palette.cyan)
            }
            if disk.smartAvailable {
                Pill(text: "SMART \(disk.smartStatusRaw) · \(disk.level.label)", color: levelColor, filled: disk.level != .good)
            } else {
                Pill(text: disk.smartPassed == true ? "SMART 已验证" : "SMART 不可用",
                     color: disk.smartPassed == true ? palette.green : palette.textSecondary)
            }
        }
    }

    private func smartSection(_ palette: Palette, disk: DiskHealthInfo, levelColor: Color) -> some View {
        let remaining = disk.remainingLifePercent ?? 0
        let hasLife = disk.remainingLifePercent != nil
        let temp = disk.temperature
        let tempColor: Color = {
            guard let temp = temp else { return palette.textTertiary }
            if temp >= 70 { return palette.red }
            if temp >= 55 { return palette.orange }
            return palette.green
        }()
        let columns = [GridItem(.adaptive(minimum: 158), spacing: 10)]
        return HStack(alignment: .top, spacing: 18) {
            VStack(spacing: 7) {
                RingGauge(fraction: hasLife ? Double(remaining) / 100.0 : 0,
                          color: hasLife ? levelColor : palette.stroke,
                          track: palette.stroke.opacity(0.5),
                          size: 128, lineWidth: 10,
                          value: hasLife ? "\(remaining)" : "--", unit: "%",
                          caption: "剩余寿命估算")
                Text(hasLife ? "寿命已用 \(disk.percentageUsed ?? 0)% · 厂商固件估算" : "厂商未提供寿命消耗字段")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textTertiary)
            }
            .frame(width: 156)

            VStack(alignment: .leading, spacing: 9) {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 9) {
                    metricTile(palette, "温度", temp.map { "\($0)°C" } ?? "不可用",
                               caption: temp == nil ? "未返回温度" : "NVMe 告警阈值约 70°C", valueColor: tempColor)
                    metricTile(palette, "可用备用空间",
                               disk.availableSpare.map { "\($0)%" } ?? "不可用",
                               caption: disk.availableSpareThreshold.map { "厂商阈值 \($0)%" } ?? "无阈值数据")
                    metricTile(palette, "累计写入",
                               disk.dataUnitsWrittenBytes.map(formatBytes) ?? "不可用",
                               caption: disk.hostWrites.map { "主机写命令 \(shortCount($0)) 次" } ?? "NVMe 数据单元换算")
                    metricTile(palette, "累计读取",
                               disk.dataUnitsReadBytes.map(formatBytes) ?? "不可用",
                               caption: disk.hostReads.map { "主机读命令 \(shortCount($0)) 次" } ?? "NVMe 数据单元换算")
                    metricTile(palette, "通电时间",
                               disk.powerOnHours.map { "\($0) 小时" } ?? "不可用",
                               caption: disk.powerOnHours.map { "约 \($0 / 24) 天" } ?? "未返回")
                    metricTile(palette, "通电次数",
                               disk.powerCycles.map { "\($0) 次" } ?? "不可用",
                               caption: "Power Cycles")
                    metricTile(palette, "不安全关机",
                               disk.unsafeShutdowns.map { "\($0) 次" } ?? "不可用",
                               caption: (disk.unsafeShutdowns ?? 0) == 0 ? "掉电次数正常" : "异常断电累计",
                               valueColor: (disk.unsafeShutdowns ?? 0) > 20 ? palette.orange : nil)
                    metricTile(palette, "介质与数据完整性错误",
                               disk.mediaErrors.map { "\($0)" } ?? "不可用",
                               caption: (disk.mediaErrors ?? 0) == 0 ? "无介质错误" : "存在介质错误，请立即备份",
                               valueColor: (disk.mediaErrors ?? 0) > 0 ? palette.red : palette.green)
                    metricTile(palette, "关键告警位",
                               disk.criticalWarning.map { String(format: "0x%02X", $0) } ?? "不可用",
                               caption: criticalWarningText(disk.criticalWarning),
                               valueColor: (disk.criticalWarning ?? 0) == 0 ? palette.green : palette.red)
                    metricTile(palette, "错误日志条目",
                               disk.errorLogEntries.map { "\($0)" } ?? "不可用",
                               caption: disk.controllerBusyMinutes.map { "控制器繁忙 \($0) 分钟" } ?? "Error Information Log")
                }
                if let notes = disk.note.isEmpty ? nil : disk.note {
                    Text(notes)
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func fallbackSection(_ palette: Palette, disk: DiskHealthInfo) -> some View {
        let columns = [GridItem(.adaptive(minimum: 158), spacing: 10)]
        return VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 9) {
                metricTile(palette, "容量", formatBytes(disk.capacityBytes), caption: "整盘容量")
                metricTile(palette, "接口", disk.busProtocol, caption: disk.locationLabel)
                metricTile(palette, "SMART 状态", disk.smartStatusRaw,
                           caption: disk.busProtocol.uppercased().contains("USB") ? "USB 接口未透传" : "smartctl 只读检测",
                           valueColor: palette.textSecondary)
                metricTile(palette, "设备节点", disk.device, caption: "只读查询")
            }
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.orange)
                    .padding(.top, 1)
                Text(disk.note)
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.cardRaised))
        }
    }

    private func footerLine(_ palette: Palette, disk: DiskHealthInfo) -> some View {
        var parts: [String] = []
        if let firmware = disk.firmware, !firmware.isEmpty { parts.append("固件 \(firmware)") }
        if let serial = disk.serialMasked { parts.append("序列号 \(serial)") }
        parts.append("容量 \(formatBytes(disk.capacityBytes))")
        parts.append("数据来源 \(disk.dataSource)")
        return HStack(spacing: 6) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 10))
                .foregroundStyle(palette.textTertiary)
            Text(parts.joined(separator: " · "))
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(palette.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Spacer(minLength: 0)
        }
    }

    // MARK: - 小部件

    private func metricTile(_ palette: Palette, _ title: String, _ value: String, caption: String, valueColor: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(palette.textTertiary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(valueColor ?? palette.textPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(caption)
                .font(.system(size: 9.5))
                .foregroundStyle(palette.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.cardRaised)
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(palette.stroke.opacity(0.55), lineWidth: 0.8))
        )
    }

    private func color(for level: DiskHealthLevel, palette: Palette) -> Color {
        switch level {
        case .good: return palette.green
        case .caution: return palette.orange
        case .risk: return palette.red
        case .unknown: return palette.textSecondary
        }
    }

    private func shortCount(_ value: UInt64) -> String {
        if value >= 100_000_000 { return String(format: "%.2f 亿", Double(value) / 100_000_000.0) }
        if value >= 10_000 { return String(format: "%.1f 万", Double(value) / 10_000.0) }
        return "\(value)"
    }

    private func criticalWarningText(_ warning: Int?) -> String {
        guard let warning = warning, warning != 0 else { return "无告警" }
        var parts: [String] = []
        if warning & 0x01 != 0 { parts.append("备用空间不足") }
        if warning & 0x02 != 0 { parts.append("温度超阈值") }
        if warning & 0x04 != 0 { parts.append("可靠性降级") }
        if warning & 0x08 != 0 { parts.append("只读模式") }
        if warning & 0x10 != 0 { parts.append("易失内存备份失败") }
        if warning & 0x20 != 0 { parts.append("持久内存只读") }
        return parts.isEmpty ? "未知告警位" : parts.joined(separator: "、")
    }

    // MARK: - 状态卡片

    private func loadingCard(_ palette: Palette) -> some View {
        Card {
            HStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text("正在读取 SMART 健康数据…")
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func emptyCard(_ palette: Palette) -> some View {
        Card {
            HStack(spacing: 9) {
                Image(systemName: "internaldrive").foregroundStyle(palette.textTertiary)
                Text("未检测到物理磁盘。")
                    .font(.system(size: 12.5))
                    .foregroundStyle(palette.textSecondary)
            }
        }
    }

    private func installHintCard(_ palette: Palette) -> some View {
        Card("启用完整硬盘健康数据", icon: "terminal") {
            VStack(alignment: .leading, spacing: 9) {
                Text("未检测到 smartctl（smartmontools）。当前仅能显示磁盘设备信息；安装后可查看 SMART 状态、温度、寿命消耗、通电时间与累计读写量。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Text("brew install smartmontools")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(palette.textPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 7).fill(palette.cardRaised)
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(palette.stroke, lineWidth: 1)))
                        .textSelection(.enabled)
                    Button("复制命令") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString("brew install smartmontools", forType: .string)
                    }
                    .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
                    Button("重新检测") { diskStore.refresh() }
                        .buttonStyle(PrimaryButtonStyle(color: palette.accent, compact: true))
                    Spacer()
                }
            }
        }
    }

    private func noteCard(_ palette: Palette) -> some View {
        Card("指标口径与安全说明", icon: "lock.shield") {
            VStack(alignment: .leading, spacing: 6) {
                Text("· 剩余寿命 = 100% − Percentage Used；Percentage Used 是厂商固件按实际 NAND 磨损估算的寿命消耗，仅供参考，不等同于保修判定。")
                Text("· 累计读/写量由 NVMe 数据单元换算（1 单元 = 1000 × 512 字节），SMART 原始值见诊断包。")
                Text("· 关键告警位（Critical Warning）：0x01 备用空间低于阈值、0x02 温度超阈值、0x04 可靠性降级、0x08 只读、0x10 易失内存备份失败、0x20 持久内存只读。")
                Text("· Apple Silicon 内置 SSD 通过 Apple Fabric 暴露 NVMe 健康日志，smartctl 7.4+ 无需 root 即可只读读取；USB 硬盘盒/转接器通常不透传 SMART，此时仅显示设备信息与不可用原因。")
                Text("· 本页全部为只读查询，不会触发短/长 SMART 自检，也不会写入或修改任何磁盘内容；发现介质错误或 SMART 失败时请优先备份数据。")
            }
            .font(.system(size: 11.5))
            .foregroundStyle(palette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
