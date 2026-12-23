import SwiftUI
import AppKit

@main
struct MacButlerApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var store: MonitorStore
    @StateObject private var diskStore: DiskHealthStore

    init() {
        MacButlerApp.handleCommandLineIfNeeded()
        let settings = AppSettings()
        let store = MonitorStore()
        store.start(interval: settings.sampleInterval)
        let diskStore = DiskHealthStore()
        diskStore.start()
        _settings = StateObject(wrappedValue: settings)
        _store = StateObject(wrappedValue: store)
        _diskStore = StateObject(wrappedValue: diskStore)
    }

    var body: some Scene {
        WindowGroup("Mac管家", id: "main") {
            ContentView(app: settings, store: store, diskStore: diskStore)
        }
        .defaultSize(width: 1260, height: 880)
        .windowResizability(.contentMinSize)

        MenuBarExtra(isInserted: Binding(
            get: { settings.menuBarEnabled },
            set: { newValue in
                if settings.menuBarEnabled != newValue { settings.menuBarEnabled = newValue }
            }
        )) {
            MenuBarContent(app: settings, store: store)
        } label: {
            MenuBarLabelView(app: settings, store: store)
        }
        .menuBarExtraStyle(.menu)
    }

    // MARK: - CLI 模式（helper / selftest / version）

    private static func handleCommandLineIfNeeded() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let first = args.first else { return }
        switch first {
        case "--helper":
            exit(PrivilegedHelper.runCLI(Array(args.dropFirst())))
        case "--selftest":
            exit(runSelfTest())
        case "--nettest":
            exit(runNetTest())
        case "--cleantest":
            exit(runCleanTest())
        case "--diskhealthtest":
            exit(runDiskHealthTest())
        case "--version":
            print("Mac管家 MacButler 3.1.0-arm64 (build 301)")
            exit(0)
        default:
            break
        }
    }

    private static func runSelfTest() -> Int32 {
        print("Mac管家 arm64 自检")
        #if arch(arm64)
        print("[PASS] 编译架构 arm64")
        #else
        print("[FAIL] 非 arm64 构建")
        #endif
        let reader = SensorReader()
        let hw = reader.hardware
        print("[INFO] 机型 \(hw.modelName) (\(hw.modelIdentifier)) · \(hw.chip) · \(hw.clusterSummary) · \(formatBytes(hw.totalMemory)) · macOS \(hw.osVersion)")
        _ = reader.sample()
        usleep(1_300_000)
        let s = reader.sample()
        var failed = 0
        func check(_ ok: Bool, _ label: String, _ detail: String) {
            print("[\(ok ? "PASS" : "FAIL")] \(label)：\(detail)")
            if !ok { failed += 1 }
        }
        check(SMCEndpoint.shared.isOpen, "AppleSMC", SMCEndpoint.shared.isOpen ? "已打开" : (SMCEndpoint.shared.openError ?? "失败"))
        check(!s.temps.clusters.isEmpty, "温度簇",
              s.temps.clusters.map { String(format: "%@ %.1f°C(峰值 %.1f, %d 路)", $0.shortName, $0.average, $0.peak, $0.sensorCount) }.joined(separator: " | "))
        print("[INFO] 风扇 \(s.fans.count) 路：" + (s.fans.isEmpty ? "无（被动散热）" : s.fans.map { String(format: "%.0f/%.0f-%.0f rpm", $0.actualRPM, $0.minRPM, $0.maxRPM) }.joined(separator: ", ")))
        print("[INFO] GPU：" + (s.gpu.map { String(format: "%@ %.0f%% 占用 %.0f MB", $0.name, $0.utilization, Double($0.inUseMemory) / 1_048_576.0) } ?? "不可用"))
        check(s.memory.total > 0 && s.memory.used > 0, "内存",
              "\(formatBytes(s.memory.used)) / \(formatBytes(s.memory.total)) (\(formatPercent(s.memory.usage * 100))) 压缩 \(formatBytes(s.memory.compressed)) 交换 \(formatBytes(s.memory.swapUsed))")
        check(s.disk.total > 0, "磁盘", "\(s.disk.name) 可用 \(formatBytes(s.disk.available)) / \(formatBytes(s.disk.total))")
        check(s.perCoreLoad.count > 0, "CPU 负载", "\(formatPercent(s.cpuLoad * 100)) · \(s.perCoreLoad.count) 线程")
        print("[INFO] 网络：\(s.net.interfaceName) \(s.net.ipv4) ↓\(formatRate(s.net.downloadBps)) ↑\(formatRate(s.net.uploadBps))")
        print("[INFO] 电池：" + (s.battery.present ? String(format: "%.0f%% 循环 %d 次", s.battery.percentage, s.battery.cycleCount) : "不适用（无内置电池）"))
        let power = PowerSettingsReader.read()
        print("[INFO] 电源：低电量模式 \(power.lowPowerMode.map { $0 ? "开" : "关" } ?? "不可用")，睡眠 \(power.sleepMinutes ?? -1) 分钟，显示器睡眠 \(power.displaySleepMinutes ?? -1) 分钟")
        print(failed == 0 ? "自检通过" : "自检失败 \(failed) 项")
        return failed == 0 ? 0 : 1
    }

    private static func runNetTest() -> Int32 {
        print("网络工具自检（Cloudflare 测速 + 逐项诊断）")
        let semaphore = DispatchSemaphore(value: 0)
        var exitCode: Int32 = 1
        Task.detached {
            let speed = await NetworkTool.speedTest()
            if speed.ok {
                print(String(format: "[PASS] 测速：下载 %@ · 上传 %@ · 延迟 %@ · %@",
                             formatSpeed(speed.downloadMbps),
                             speed.uploadMbps.map { formatSpeed($0) } ?? "不可用",
                             speed.latencyMs.map { String(format: "%.0f ms", $0) } ?? "不可用",
                             speed.detail))
            } else {
                print("[FAIL] 测速：\(speed.detail)")
            }
            let items = await NetworkTool.diagnose()
            for item in items {
                print("[\(item.ok ? "PASS" : "WARN")] \(item.title)：\(item.detail)")
            }
            exitCode = speed.ok && items.contains(where: { $0.title.hasPrefix("HTTPS") && $0.ok }) ? 0 : 1
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 120)
        return exitCode
    }

    private static func runDiskHealthTest() -> Int32 {
        print("硬盘健康自检（仅只读查询 SMART）")
        let smartctl = DiskHealthReader.smartctlPath()
        print("[INFO] smartctl：" + (smartctl ?? "未检测到（将回退 diskutil）"))
        let disks = DiskHealthReader.readAll()
        if disks.isEmpty {
            print("[FAIL] 未发现物理磁盘")
            return 1
        }
        var failed = 0
        for d in disks {
            print("[INFO] \(d.device) \(d.model) · \(formatBytes(d.capacityBytes)) · \(d.locationLabel) · \(d.kindLabel) · 来源 \(d.dataSource)")
            if d.smartAvailable {
                let temp = d.temperature.map { "\($0)°C" } ?? "-"
                let used = d.percentageUsed.map { "\($0)%" } ?? "-"
                print(String(format: "[PASS] SMART %@ · 温度 %@ · 寿命已用 %@ · 备用 %@/%@%% · 写入 %@ · 通电 %@ 小时 · 通电次数 %@ · 不安全关机 %@ · 介质错误 %@",
                             d.smartStatusRaw, temp, used,
                             d.availableSpare.map(String.init) ?? "-",
                             d.availableSpareThreshold.map(String.init) ?? "-",
                             d.dataUnitsWrittenBytes.map(formatBytes) ?? "-",
                             d.powerOnHours.map(String.init) ?? "-",
                             d.powerCycles.map(String.init) ?? "-",
                             d.unsafeShutdowns.map(String.init) ?? "-",
                             d.mediaErrors.map(String.init) ?? "-"))
                if d.level == .risk { failed += 1 }
            } else {
                print("[WARN] SMART 不可用（\(d.smartStatusRaw)）：\(d.note)")
            }
        }
        print(failed == 0 ? "硬盘健康自检通过" : "硬盘健康自检发现 \(failed) 块风险磁盘")
        return failed == 0 ? 0 : 1
    }

    private static func runCleanTest() -> Int32 {
        print("存储清理自检（仅扫描，不移入废纸篓）")
        let semaphore = DispatchSemaphore(value: 0)
        var exitCode: Int32 = 1
        let start = Date()
        Task.detached {
            let categories = await CleanupEngine.scan()
            let elapsed = Date().timeIntervalSince(start)
            let all = categories.flatMap { $0.items }
            let total = all.reduce(UInt64(0)) { $0 + $1.sizeBytes }
            print(String(format: "[INFO] 扫描耗时 %.1f 秒，命中 %d 项，合计 %@", elapsed, all.count, formatBytes(total)))
            for category in categories {
                print("[INFO] \(category.name) \(formatBytes(category.totalBytes))：")
                for item in category.items.prefix(5) {
                    print("   - \(item.name)  \(formatBytes(item.sizeBytes))")
                }
            }
            exitCode = 0
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 90)
        return exitCode
    }
}

struct MenuBarLabelView: View {
    @ObservedObject var app: AppSettings
    @ObservedObject var store: MonitorStore

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "gauge.with.dots.needle.67percent")
            Text(menuBarTitle(snapshot: store.snapshot, settings: app))
                .monospacedDigit()
        }
    }
}
