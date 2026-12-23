import Foundation

struct AppEntry: Identifiable, Hashable {
    let id: String
    let name: String
    let version: String
    let bundleID: String
    let path: String
    let sizeBytes: UInt64
}

enum AppInventory {
    static func scan() async -> [AppEntry] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let fm = FileManager.default
                let dirs = ["/Applications", NSHomeDirectory() + "/Applications"]
                var apps: [AppEntry] = []
                for dir in dirs where fm.fileExists(atPath: dir) {
                    guard let enumerator = fm.enumerator(at: URL(fileURLWithPath: dir),
                                                         includingPropertiesForKeys: [.isDirectoryKey],
                                                         options: [.skipsHiddenFiles, .skipsPackageDescendants],
                                                         errorHandler: { _, _ in true }) else { continue }
                    var guardCount = 0
                    while let url = enumerator.nextObject() as? URL {
                        guardCount += 1
                        if guardCount > 4000 { break }
                        guard url.pathExtension.lowercased() == "app" else { continue }
                        enumerator.skipDescendants()
                        guard let bundle = Bundle(url: url) else { continue }
                        let info = bundle.infoDictionary ?? [:]
                        let name = (info["CFBundleDisplayName"] as? String)
                            ?? (info["CFBundleName"] as? String)
                            ?? url.deletingPathExtension().lastPathComponent
                        let version = (info["CFBundleShortVersionString"] as? String)
                            ?? (info["CFBundleVersion"] as? String) ?? "-"
                        let bundleID = bundle.bundleIdentifier ?? "-"
                        let size = CleanupEngine.directorySize(url)
                        apps.append(AppEntry(id: url.path, name: name, version: version,
                                             bundleID: bundleID, path: url.path, sizeBytes: size))
                    }
                }
                let unique = Dictionary(grouping: apps, by: { $0.path }).compactMap { $0.value.first }
                continuation.resume(returning: unique.sorted { $0.sizeBytes > $1.sizeBytes })
            }
        }
    }

    static func isSafeToTrash(_ path: String) -> Bool {
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        let allowedPrefixes = ["/Applications/", NSHomeDirectory() + "/Applications/"]
        return standardized.hasSuffix(".app") && allowedPrefixes.contains(where: { standardized.hasPrefix($0) })
    }

    static func moveToTrash(_ entries: [AppEntry]) -> (done: [AppEntry], failed: [(AppEntry, String)]) {
        let fm = FileManager.default
        var done: [AppEntry] = []
        var failed: [(AppEntry, String)] = []
        for entry in entries {
            guard isSafeToTrash(entry.path) else {
                failed.append((entry, "只能卸载应用程序目录中的 .app"))
                continue
            }
            do {
                try fm.trashItem(at: URL(fileURLWithPath: entry.path), resultingItemURL: nil)
                done.append(entry)
            } catch {
                failed.append((entry, error.localizedDescription))
            }
        }
        return (done, failed)
    }
}
