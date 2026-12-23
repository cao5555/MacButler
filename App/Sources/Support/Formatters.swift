import Foundation
import SwiftUI

func formatBytes(_ bytes: UInt64) -> String {
    let value = Double(bytes)
    if value >= 1_073_741_824 { return String(format: "%.1f GB", value / 1_073_741_824) }
    if value >= 1_048_576 { return String(format: "%.0f MB", value / 1_048_576) }
    if value >= 1024 { return String(format: "%.0f KB", value / 1024) }
    return String(format: "%.0f B", value)
}

func formatRate(_ bytesPerSecond: Double) -> String {
    let value = max(0, bytesPerSecond)
    if value >= 1_048_576 { return String(format: "%.1f MB/s", value / 1_048_576) }
    if value >= 1024 { return String(format: "%.0f KB/s", value / 1024) }
    return String(format: "%.0f B/s", value)
}

func formatPercent(_ percent: Double) -> String {
    String(format: "%.0f%%", min(999, max(0, percent)))
}

func formatTemperature(_ value: Double?, placeholder: String = "--") -> String {
    guard let value = value else { return placeholder }
    return String(format: "%.1f°C", value)
}

func formatUptime(_ seconds: TimeInterval) -> String {
    let total = Int(seconds)
    let days = total / 86400
    let hours = (total % 86400) / 3600
    let minutes = (total % 3600) / 60
    if days > 0 { return "\(days) 天 \(hours) 小时" }
    if hours > 0 { return "\(hours) 小时 \(minutes) 分" }
    return "\(minutes) 分"
}

func formatSpeed(_ mbps: Double) -> String {
    if mbps >= 100 { return String(format: "%.0f Mbps", mbps) }
    if mbps >= 10 { return String(format: "%.1f Mbps", mbps) }
    return String(format: "%.2f Mbps", mbps)
}

func formatColorHex(_ hex: UInt32, opacity: Double = 1) -> Color {
    let r = Double((hex >> 16) & 0xFF) / 255.0
    let g = Double((hex >> 8) & 0xFF) / 255.0
    let b = Double(hex & 0xFF) / 255.0
    return Color(.sRGB, red: r, green: g, blue: b, opacity: opacity)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self = formatColorHex(hex, opacity: opacity)
    }
}
