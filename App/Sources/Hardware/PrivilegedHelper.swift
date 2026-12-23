import Foundation
import Darwin

enum HelperResult {
    case success(String)
    case failure(String)
}

enum PrivilegedHelper {
    static var executablePath: String {
        Bundle.main.executablePath ?? CommandLine.arguments[0]
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// 通过系统授权对话框以 root 身份执行本程序的 --helper 子命令。
    static func run(_ args: [String], timeout: TimeInterval = 60) -> HelperResult {
        let command = ([executablePath] + args).map(shellQuote).joined(separator: " ")
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escaped)\" with administrator privileges"
        let result = Shell.run("/usr/bin/osascript", ["-e", script], timeout: timeout)
        if result.status == 0 {
            return .success(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        let err = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        if err.contains("-128") || err.localizedCaseInsensitiveContains("cancel") {
            return .failure("已取消管理员授权")
        }
        return .failure(err.isEmpty ? "授权执行失败（退出码 \(result.status)）" : err)
    }

    static func setFan(index: Int, rpm: Double) -> HelperResult {
        run(["--helper", "fan", "\(index)", String(format: "%.0f", rpm)])
    }

    static func resetFanAuto(index: Int) -> HelperResult {
        run(["--helper", "fanauto", "\(index)"])
    }

    static func setLowPowerMode(_ enabled: Bool) -> HelperResult {
        run(["--helper", "lowpower", enabled ? "1" : "0"], timeout: 30)
    }

    // MARK: - root 子命令入口

    /// 返回进程退出码。仅由 --helper 触发，运行前已确认无 GUI。
    static func runCLI(_ args: [String]) -> Int32 {
        guard geteuid() == 0 else {
            print("ERR 需要管理员权限")
            return 2
        }
        guard let action = args.first else {
            print("ERR 缺少子命令")
            return 2
        }
        switch action {
        case "fan", "fanauto":
            guard args.count >= 2, let index = Int(args[1]), index >= 0, index < 8 else {
                print("ERR 风扇编号无效")
                return 2
            }
            let smc = SMCEndpoint.shared
            guard smc.isOpen else {
                print("ERR \(smc.openError ?? "无法打开 AppleSMC")")
                return 1
            }
            guard let mn = smc.readFloat("F\(index)Mn"), let mx = smc.readFloat("F\(index)Mx") else {
                print("ERR 未找到风扇 \(index) 的转速范围")
                return 1
            }
            let key = "F\(index)Tg"
            var target: Float
            if action == "fanauto" {
                target = mn
            } else {
                guard args.count >= 3, let rpm = Double(args[2]), rpm.isFinite else {
                    print("ERR 目标转速无效")
                    return 2
                }
                target = Float(min(Double(mx), max(Double(mn), rpm)))
            }
            guard smc.writeFloat(key, value: target) else {
                print("ERR 系统拒绝写入 \(key)（AppleSMC 返回失败）")
                return 1
            }
            usleep(450_000)
            let readback = smc.readFloat(key) ?? -1
            let actual = smc.readFloat("F\(index)Ac") ?? -1
            let tolerance = max(40.0, Double(target) * 0.03)
            if abs(Double(readback) - Double(target)) > tolerance {
                if action == "fan" && target > mn {
                    _ = smc.writeFloat(key, value: mn)
                    print(String(format: "ERR 写入被系统温控接管：目标 %.0f rpm，回读 %.0f rpm，已交还自动", Double(target), Double(readback)))
                } else {
                    print(String(format: "WARN 回读不一致：目标 %.0f rpm，回读 %.0f rpm，实际 %.0f rpm", Double(target), Double(readback), Double(actual)))
                }
                return 3
            }
            print(String(format: "OK target=%.0f readback=%.0f actual=%.0f", Double(target), Double(readback), Double(actual)))
            return 0
        case "lowpower":
            guard args.count >= 2, let on = Int(args[1]) else {
                print("ERR 参数无效")
                return 2
            }
            let result = Shell.run("/usr/bin/pmset", ["-a", "lowpowermode", on != 0 ? "1" : "0"], timeout: 10)
            guard result.status == 0 else {
                print("ERR pmset 执行失败：\(result.stderr.trimmingCharacters(in: .whitespacesAndNewlines))")
                return 1
            }
            usleep(200_000)
            let current = PowerSettingsReader.read().lowPowerMode
            if current == nil {
                print("ERR 无法回读低电量模式状态")
                return 3
            }
            print("OK lowpowermode=\(on)")
            return 0
        default:
            print("ERR 未知子命令 \(action)")
            return 2
        }
    }
}
