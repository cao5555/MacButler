import SwiftUI

struct CleanupView: View {
    @ObservedObject var app: AppSettings
    @Environment(\.colorScheme) private var scheme
    @State private var categories: [CleanupCategory] = []
    @State private var selected: Set<String> = []
    @State private var scanning = false
    @State private var showConfirm = false
    @State private var message = ""
    @State private var messageOK = true
    @State private var hasScanned = false

    var body: some View {
        let palette = app.palette(for: scheme)
        let allItems = categories.flatMap { $0.items }
        let selectedItems = allItems.filter { selected.contains($0.path) }
        let selectedBytes = selectedItems.reduce(UInt64(0)) { $0 + $1.sizeBytes }
        let totalBytes = allItems.reduce(UInt64(0)) { $0 + $1.sizeBytes }

        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("可清理 \(formatBytes(totalBytes))")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.textPrimary)
                                .monospacedDigit()
                            Text(hasScanned ? "共 \(allItems.count) 项 · 已选 \(selectedItems.count) 项 \(formatBytes(selectedBytes))" : "扫描用户级缓存、日志与开发者缓存，不触碰文档 / 桌面 / 下载")
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.textSecondary)
                        }
                        Spacer()
                        Button(scanning ? "扫描中…" : "重新扫描") { scan() }
                            .buttonStyle(SecondaryButtonStyle(textColor: palette.textSecondary, borderColor: palette.stroke))
                            .disabled(scanning)
                        Button("移入废纸篓") { showConfirm = true }
                            .buttonStyle(PrimaryButtonStyle(color: palette.red))
                            .disabled(selectedItems.isEmpty || scanning)
                    }
                    if !message.isEmpty {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: messageOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(messageOK ? palette.green : palette.orange)
                            Text(message)
                                .font(.system(size: 11.5))
                                .foregroundStyle(messageOK ? palette.textSecondary : palette.orange)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if scanning && categories.isEmpty {
                    Card {
                        HStack(spacing: 10) {
                            ProgressView().controlSize(.small)
                            Text("正在统计缓存目录体积，可能需要几秒钟…")
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                    }
                } else if hasScanned && categories.isEmpty {
                    Card {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal").foregroundStyle(palette.green)
                            Text("很干净，没有发现可清理的缓存项。")
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.textSecondary)
                        }
                    }
                }

                ForEach(categories) { category in
                    categoryCard(palette, category: category)
                }

                Card("清理边界", icon: "lock.shield") {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("· 只扫描 ~/Library/Caches、~/Library/Logs、~/Library/Developer/Xcode/DerivedData、~/.npm/_cacache 与 ~/.gradle/caches。")
                        Text("· 清理动作是「移入废纸篓」而非永久删除，误删可随时从废纸篓恢复。")
                        Text("· 不清理系统级 /Library、/System 以及文档、桌面、下载、照片等内容目录；应用卸载请前往「应用管理」。")
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear { if !hasScanned { scan() } }
        .alert("移入废纸篓？", isPresented: $showConfirm) {
            Button("取消", role: .cancel) {}
            Button("移入废纸篓", role: .destructive) { trashSelected() }
        } message: {
            Text("将把所选的 \(selectedItems.count) 项（约 \(formatBytes(selectedBytes))）移到废纸篓，之后可从废纸篓恢复。缓存被清理后应用会在需要时重新生成。")
        }
    }

    private func categoryCard(_ palette: Palette, category: CleanupCategory) -> some View {
        let paths = Set(category.items.map { $0.path })
        let allSelected = !paths.isEmpty && paths.isSubset(of: selected)
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: category.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.accent)
                    Text(category.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(formatBytes(category.totalBytes))
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Button(allSelected ? "取消全选" : "全选") {
                        if allSelected {
                            selected.subtract(paths)
                        } else {
                            selected.formUnion(paths)
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(palette.accent)
                }
                ForEach(category.items) { item in
                    HStack(spacing: 9) {
                        Button {
                            if selected.contains(item.path) { selected.remove(item.path) } else { selected.insert(item.path) }
                        } label: {
                            Image(systemName: selected.contains(item.path) ? "checkmark.square.fill" : "square")
                                .font(.system(size: 14))
                                .foregroundStyle(selected.contains(item.path) ? palette.accent : palette.textTertiary)
                        }
                        .buttonStyle(.plain)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(item.detail)
                                .font(.system(size: 10.5))
                                .foregroundStyle(palette.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(formatBytes(item.sizeBytes))
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.textSecondary)
                    }
                    .padding(.vertical, 3)
                    if item.id != category.items.last?.id {
                        Rectangle().fill(palette.stroke.opacity(0.25)).frame(height: 0.5)
                    }
                }
            }
        }
    }

    private func scan() {
        scanning = true
        message = ""
        Task {
            let found = await CleanupEngine.scan()
            await MainActor.run {
                categories = found
                selected = []
                scanning = false
                hasScanned = true
            }
        }
    }

    private func trashSelected() {
        let items = categories.flatMap { $0.items }.filter { selected.contains($0.path) }
        let outcome = CleanupEngine.trash(items)
        messageOK = outcome.failed.isEmpty
        if outcome.failed.isEmpty {
            message = "已移入废纸篓 \(outcome.trashed.count) 项，释放约 \(formatBytes(outcome.trashed.reduce(UInt64(0)) { $0 + $1.sizeBytes }))。"
        } else {
            let reason = outcome.failed.first.map { "\($0.0.name)：\($0.1)" } ?? ""
            message = "已移入废纸篓 \(outcome.trashed.count) 项，\(outcome.failed.count) 项失败（\(reason)）。"
        }
        scan()
    }
}
