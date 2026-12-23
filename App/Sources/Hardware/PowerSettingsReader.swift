import Foundation

enum PowerSettingsReader {
    static func read() -> PowerSettings {
        let result = Shell.run("/usr/bin/pmset", ["-g"])
        var map: [String: String] = [:]
        var currentSection = false
        for rawLine in result.stdout.split(separator: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("Currently in use") { currentSection = true; continue }
            if line.hasPrefix("System-wide") { currentSection = false; continue }
            guard !line.isEmpty else { continue }
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard parts.count >= 2 else { continue }
            let key = String(parts[0])
            if currentSection {
                map[key] = String(parts[1])
            } else if key == "SleepDisabled" {
                map[key] = String(parts[1])
            }
        }
        func minutes(_ key: String) -> Int? {
            guard let v = map[key] else { return nil }
            return Int(v)
        }
        let lowPower: Bool? = map["lowpowermode"].flatMap { Int($0) }.map { $0 != 0 }
        return PowerSettings(lowPowerMode: lowPower,
                             sleepMinutes: minutes("sleep"),
                             displaySleepMinutes: minutes("displaysleep"),
                             diskSleepMinutes: minutes("disksleep"),
                             raw: map)
    }
}
