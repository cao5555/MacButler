import Foundation

struct CleanupItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let path: String
    let sizeBytes: UInt64
    let category: String
    let detail: String
}

struct CleanupCategory: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let icon: String
    let items: [CleanupItem]
    var totalBytes: UInt64 { items.reduce(0) { $0 + $1.sizeBytes } }
}

enum CleanupEngine {
    /// 使用系统 du 统计目录体积，带超时保护：个别缓存目录可能包含海量小文件或异常挂载点，
    /// 超时会被终止并计为 0，避免整个扫描被单个目录拖死。
    static func directorySize(_ url: URL, timeout: TimeInterval = 5.0) -> UInt64 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/du")
        process.arguments = ["-sk", "-x", url.path]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return 0
        }
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning && Date() < deadline {
            usleep(15_000)
        }
        if process.isRunning {
            process.terminate()
            return 0
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let text = String(data: data, encoding: .utf8),
              let first = text.split(whereSeparator: { $0 == "\t" || $0 == " " }).first,
              let kb = UInt64(first) else { return 0 }
        return kb * 1024
    }

    /// 只允许清理用户级缓存/日志/开发者缓存，绝不触及个人文档目录。
    static func isSafeToTrash(_ path: String) -> Bool {
        let home = NSHomeDirectory()
        let allowed = [
            home + "/Library/Caches/",
            home + "/Library/Logs/",
            home + "/Library/Developer/",
            home + "/.npm/",
            home + "/.gradle/caches/",
            home + "/.cache/"
        ]
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        let forbidden = [home + "/Documents/", home + "/Desktop/", home + "/Downloads/", home + "/Pictures/"]
        if forbidden.contains(where: { standardized.hasPrefix($0) }) { return false }
        return allowed.contains(where: { standardized.hasPrefix($0) }) && standardized != "/"
    }

    private static func subgroups(in directory: URL, category: String, detail: String,
                                  minSize: UInt64, limit: Int) -> [CleanupItem] {
        guard let entries = try? FileManager.default.contentsOfDirectory(at: directory,
                                                                         includingPropertiesForKeys: [.isDirectoryKey],
                                                                         options: [.skipsHiddenFiles]) else { return [] }
        let dirs = entries.filter { url in
            (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        }
        guard !dirs.isEmpty else { return [] }
        // 并发统计各子目录体积（每个 du 独立超时），避免顺序扫描被单目录拖慢。
        let lock = NSLock()
        var found: [(URL, UInt64)] = []
        DispatchQueue.concurrentPerform(iterations: dirs.count) { index in
            let url = dirs[index]
            let size = directorySize(url)
            if size >= minSize {
                lock.lock()
                found.append((url, size))
                lock.unlock()
            }
        }
        return found.sorted { $0.1 > $1.1 }.prefix(limit).map { url, size in
            CleanupItem(name: url.lastPathComponent, path: url.path, sizeBytes: size, category: category, detail: detail)
        }
    }

    static func scan() async -> [CleanupCategory] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let home = URL(fileURLWithPath: NSHomeDirectory())
                let fm = FileManager.default
                var categories: [CleanupCategory] = []

                // 1. 用户缓存
                let cachesDir = home.appendingPathComponent("Library/Caches")
                let cacheItems = subgroups(in: cachesDir, category: "用户缓存",
                                           detail: "应用缓存，删除后应用按需重建", minSize: 1_000_000, limit: 14)
                if !cacheItems.isEmpty {
                    categories.append(CleanupCategory(name: "用户缓存", icon: "shippingbox", items: cacheItems))
                }

                // 2. 日志与崩溃报告
                var logItems = subgroups(in: home.appendingPathComponent("Library/Logs"), category: "日志与诊断",
                                         detail: "应用与系统诊断日志", minSize: 100_000, limit: 10)
                let crashDir = home.appendingPathComponent("Library/Logs/DiagnosticReports")
                if fm.fileExists(atPath: crashDir.path), !logItems.contains(where: { $0.path == crashDir.path }) {
                    let size = directorySize(crashDir, timeout: 3)
                    if size >= 100_000 {
                        logItems.insert(CleanupItem(name: "DiagnosticReports", path: crashDir.path, sizeBytes: size,
                                                    category: "日志与诊断", detail: "崩溃报告"), at: 0)
                    }
                }
                if !logItems.isEmpty {
                    categories.append(CleanupCategory(name: "日志与诊断", icon: "doc.text", items: logItems))
                }

                // 3. 开发者缓存
                var devItems: [CleanupItem] = []
                let derived = home.appendingPathComponent("Library/Developer/Xcode/DerivedData")
                devItems += subgroups(in: derived, category: "开发者缓存", detail: "Xcode 派生数据，重新编译会自动生成",
                                      minSize: 5_000_000, limit: 8)
                let npmCache = home.appendingPathComponent(".npm/_cacache")
                if fm.fileExists(atPath: npmCache.path) {
                    let size = directorySize(npmCache)
                    if size >= 5_000_000 {
                        devItems.append(CleanupItem(name: "npm _cacache", path: npmCache.path, sizeBytes: size,
                                                    category: "开发者缓存", detail: "npm 本地包缓存"))
                    }
                }
                let gradleCache = home.appendingPathComponent(".gradle/caches")
                if fm.fileExists(atPath: gradleCache.path) {
                    let size = directorySize(gradleCache)
                    if size >= 5_000_000 {
                        devItems.append(CleanupItem(name: "Gradle caches", path: gradleCache.path, sizeBytes: size,
                                                    category: "开发者缓存", detail: "Gradle 依赖缓存"))
                    }
                }
                if !devItems.isEmpty {
                    categories.append(CleanupCategory(name: "开发者缓存", icon: "hammer", items: devItems))
                }
                continuation.resume(returning: categories)
            }
        }
    }

    struct TrashOutcome {
        let trashed: [CleanupItem]
        let failed: [(CleanupItem, String)]
    }

    /// 移入废纸篓（可由用户恢复），不执行不可逆删除。
    static func trash(_ items: [CleanupItem]) -> TrashOutcome {
        let fm = FileManager.default
        var trashed: [CleanupItem] = []
        var failed: [(CleanupItem, String)] = []
        for item in items {
            guard isSafeToTrash(item.path) else {
                failed.append((item, "路径不在允许清理的缓存目录内，已跳过"))
                continue
            }
            let url = URL(fileURLWithPath: item.path)
            if !fm.fileExists(atPath: url.path) {
                failed.append((item, "已不存在"))
                continue
            }
            do {
                try fm.trashItem(at: url, resultingItemURL: nil)
                trashed.append(item)
            } catch {
                failed.append((item, error.localizedDescription))
            }
        }
        return TrashOutcome(trashed: trashed, failed: failed)
    }
}
