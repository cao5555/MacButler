import SwiftUI
import AppKit

struct AppsView: View {
    @ObservedObject var app: AppSettings
    @Environment(\.colorScheme) private var scheme
    @State private var apps: [AppEntry] = []
    @State private var query = ""
    @State private var sortBySize = true
    @State private var scanning = false
    @State private var hasScanned = false
    @State private var pendingUninstall: AppEntry?
    @State private var message = ""
    @State private var messageOK = true

    var body: some View {
        let palette = app.palette(for: scheme)
        let filtered = apps.filter { entry in
            query.trimmingCharacters(in: .whitespaces).isEmpty
                || entry.name.localizedCaseInsensitiveContains(query)
                || entry.bundleID.localizedCaseInsensitiveContains(query)
        }
        let ordered = filtered.sorted { a, b in
            sortBySize ? a.sizeBytes > b.sizeBytes : a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
        let totalSize = apps.reduce(UInt64(0)) { $0 + $1.sizeBytes }

        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("已安装 \(apps.count) 个应用 · 共 \(formatBytes(totalSize))")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(palette.textPrimary)
                                    .monospacedDigit()
                                Text("扫描 /Applications 与 ~/Applications；卸载为移入废纸篓，可恢复。")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer()
                            Button(scanning ? "扫描中…" : "重新扫描") { scan() }
                                .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke))
                                .disabled(scanning)
                        }
                        HStack(spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.textTertiary)
                                TextField("搜索应用名称或 Bundle ID", text: $query)
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(palette.textPrimary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 8).fill(palette.cardRaised)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.stroke, lineWidth: 1)))
                            Button(sortBySize ? "按体积排序" : "按名称排序") {
                                sortBySize.toggle()
                            }
                            .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
                        }
                        if !message.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: messageOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(messageOK ? palette.green : palette.orange)
                                Text(message)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(messageOK ? palette.textSecondary : palette.orange)
                            }
                        }
                    }
                }

                if scanning && apps.isEmpty {
                    Card {
                        HStack(spacing: 10) {
                            ProgressView().controlSize(.small)
                            Text("正在统计应用体积…")
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.textSecondary)
                        }
                    }
                } else {
                    Card {
                        VStack(spacing: 0) {
                            ForEach(Array(ordered.enumerated()), id: \.element.id) { index, entry in
                                HStack(spacing: 10) {
                                    Image(nsImage: NSWorkspace.shared.icon(forFile: entry.path))
                                        .resizable()
                                        .frame(width: 30, height: 30)
                                    VStack(alignment: .leading, spacing: 1) {
                                        HStack(spacing: 6) {
                                            Text(entry.name)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(palette.textPrimary)
                                                .lineLimit(1)
                                            Text("v\(entry.version)")
                                                .font(.system(size: 10.5, design: .monospaced))
                                                .foregroundStyle(palette.textTertiary)
                                        }
                                        Text("\(entry.bundleID) · \(URL(fileURLWithPath: entry.path).deletingLastPathComponent().path)")
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(palette.textTertiary)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    }
                                    Spacer(minLength: 8)
                                    Text(formatBytes(entry.sizeBytes))
                                        .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(palette.textSecondary)
                                        .frame(width: 86, alignment: .trailing)
                                    Button {
                                        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: entry.path)])
                                    } label: {
                                        Image(systemName: "folder").font(.system(size: 11, weight: .medium))
                                    }
                                    .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke, compact: true))
                                    .help("在访达中显示")
                                    Button {
                                        pendingUninstall = entry
                                    } label: {
                                        Text("卸载").font(.system(size: 11.5, weight: .medium))
                                    }
                                    .buttonStyle(SecondaryButtonStyle(textColor: palette.red, borderColor: palette.red.opacity(0.6), compact: true))
                                    .disabled(!AppInventory.isSafeToTrash(entry.path))
                                }
                                .padding(.vertical, 7)
                                if index < ordered.count - 1 {
                                    Rectangle().fill(palette.stroke.opacity(0.25)).frame(height: 0.5)
                                }
                            }
                            if ordered.isEmpty {
                                Text("没有匹配的应用")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(palette.textTertiary)
                                    .padding(.vertical, 20)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear { if !hasScanned { scan() } }
        .alert("卸载应用？", isPresented: Binding(get: { pendingUninstall != nil }, set: { if !$0 { pendingUninstall = nil } })) {
            Button("取消", role: .cancel) { pendingUninstall = nil }
            Button("移入废纸篓", role: .destructive) {
                if let entry = pendingUninstall { uninstall(entry) }
                pendingUninstall = nil
            }
        } message: {
            if let entry = pendingUninstall {
                Text("将把「\(entry.name)」移到废纸篓。应用残留的偏好设置与支持文件不会自动删除，如需彻底清理可稍后手动检查 ~/Library/Application Support。")
            }
        }
    }

    private func scan() {
        scanning = true
        message = ""
        Task {
            let found = await AppInventory.scan()
            await MainActor.run {
                apps = found
                scanning = false
                hasScanned = true
            }
        }
    }

    private func uninstall(_ entry: AppEntry) {
        let outcome = AppInventory.moveToTrash([entry])
        if let failed = outcome.failed.first {
            messageOK = false
            message = "卸载失败：\(failed.1)"
        } else {
            messageOK = true
            message = "已把「\(entry.name)」移入废纸篓，释放 \(formatBytes(entry.sizeBytes))。"
        }
        apps.removeAll { $0.path == entry.path }
    }
}
