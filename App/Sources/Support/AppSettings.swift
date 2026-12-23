import Foundation
import SwiftUI
import ServiceManagement

enum AppearanceChoice: String, CaseIterable, Identifiable {
    case system, dark, light

    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .dark: return "深色"
        case .light: return "浅色"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    case blue, cyan, purple, orange, pink

    var id: String { rawValue }
    var label: String {
        switch self {
        case .blue: return "远山蓝"
        case .cyan: return "青瓷"
        case .purple: return "暮紫"
        case .orange: return "暖橙"
        case .pink: return "樱粉"
        }
    }
    var darkColor: Color {
        switch self {
        case .blue: return Color(hex: 0x4DA8FF)
        case .cyan: return Color(hex: 0x2DD4BF)
        case .purple: return Color(hex: 0xA78BFA)
        case .orange: return Color(hex: 0xFB923C)
        case .pink: return Color(hex: 0xF472B6)
        }
    }
    var lightColor: Color {
        switch self {
        case .blue: return Color(hex: 0x1D6FE0)
        case .cyan: return Color(hex: 0x0F766E)
        case .purple: return Color(hex: 0x6D28D9)
        case .orange: return Color(hex: 0xC2410C)
        case .pink: return Color(hex: 0xBE185D)
        }
    }
}

final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var appearance: AppearanceChoice {
        didSet { defaults.set(appearance.rawValue, forKey: "appearance") }
    }
    @Published var accent: AccentChoice {
        didSet { defaults.set(accent.rawValue, forKey: "accent") }
    }
    @Published var sampleInterval: Double {
        didSet { defaults.set(sampleInterval, forKey: "sampleInterval") }
    }
    @Published var tempThreshold: Double {
        didSet { defaults.set(tempThreshold, forKey: "tempThreshold") }
    }
    @Published var menuBarEnabled: Bool {
        didSet { defaults.set(menuBarEnabled, forKey: "menuBarEnabled") }
    }
    @Published var menuBarShowTemp: Bool {
        didSet { defaults.set(menuBarShowTemp, forKey: "menuBarShowTemp") }
    }
    @Published var menuBarShowFan: Bool {
        didSet { defaults.set(menuBarShowFan, forKey: "menuBarShowFan") }
    }
    @Published var menuBarShowLoad: Bool {
        didSet { defaults.set(menuBarShowLoad, forKey: "menuBarShowLoad") }
    }
    @Published var menuBarShowNet: Bool {
        didSet { defaults.set(menuBarShowNet, forKey: "menuBarShowNet") }
    }
    @Published var launchAtLogin: Bool {
        didSet {
            guard !suppressLoginToggle else { return }
            applyLaunchAtLogin(launchAtLogin)
        }
    }
    @Published var launchAtLoginMessage: String?

    private var suppressLoginToggle = false

    init() {
        appearance = AppearanceChoice(rawValue: defaults.string(forKey: "appearance") ?? "dark") ?? .dark
        accent = AccentChoice(rawValue: defaults.string(forKey: "accent") ?? "blue") ?? .blue
        let storedInterval = defaults.double(forKey: "sampleInterval")
        sampleInterval = storedInterval > 0 ? storedInterval : 1.0
        let storedThreshold = defaults.double(forKey: "tempThreshold")
        tempThreshold = storedThreshold > 0 ? storedThreshold : 90.0
        menuBarEnabled = defaults.object(forKey: "menuBarEnabled") as? Bool ?? true
        menuBarShowTemp = defaults.object(forKey: "menuBarShowTemp") as? Bool ?? true
        menuBarShowFan = defaults.object(forKey: "menuBarShowFan") as? Bool ?? true
        menuBarShowLoad = defaults.object(forKey: "menuBarShowLoad") as? Bool ?? false
        menuBarShowNet = defaults.object(forKey: "menuBarShowNet") as? Bool ?? false
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
                launchAtLoginMessage = SMAppService.mainApp.status == .enabled ? "已开启登录时启动" : "系统未接受启动项注册"
            } else {
                try SMAppService.mainApp.unregister()
                launchAtLoginMessage = "已关闭登录时启动"
            }
            if launchAtLoginMessage?.hasPrefix("系统未接受") == true {
                suppressLoginToggle = true
                launchAtLogin = false
                suppressLoginToggle = false
            }
        } catch {
            launchAtLoginMessage = "启动项设置失败：\(error.localizedDescription)"
            suppressLoginToggle = true
            launchAtLogin = SMAppService.mainApp.status == .enabled
            suppressLoginToggle = false
        }
    }

    func palette(for scheme: ColorScheme) -> Palette {
        Palette.make(dark: scheme == .dark, accent: accent)
    }
}

struct Palette {
    let isDark: Bool
    let background: Color
    let sidebar: Color
    let card: Color
    let cardRaised: Color
    let stroke: Color
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let accent: Color
    let accentSoft: Color
    let green: Color
    let orange: Color
    let red: Color
    let purple: Color
    let cyan: Color
    let chartGrid: Color

    static func make(dark: Bool, accent choice: AccentChoice) -> Palette {
        if dark {
            return Palette(
                isDark: true,
                background: Color(hex: 0x0B111B),
                sidebar: Color(hex: 0x0E1624),
                card: Color(hex: 0x141F31),
                cardRaised: Color(hex: 0x1B2940),
                stroke: Color(hex: 0x24354E),
                textPrimary: Color(hex: 0xEAF1FB),
                textSecondary: Color(hex: 0x9DB2CD),
                textTertiary: Color(hex: 0x7B90AD),
                accent: choice.darkColor,
                accentSoft: choice.darkColor.opacity(0.16),
                green: Color(hex: 0x34D399),
                orange: Color(hex: 0xFBBF24),
                red: Color(hex: 0xF87171),
                purple: Color(hex: 0xA78BFA),
                cyan: Color(hex: 0x22D3EE),
                chartGrid: Color(hex: 0x2A3D59)
            )
        }
        return Palette(
            isDark: false,
            background: Color(hex: 0xF1F5FA),
            sidebar: Color(hex: 0xFFFFFF),
            card: Color(hex: 0xFFFFFF),
            cardRaised: Color(hex: 0xF5F9FF),
            stroke: Color(hex: 0xD9E3F0),
            textPrimary: Color(hex: 0x0E1B2E),
            textSecondary: Color(hex: 0x465B77),
            textTertiary: Color(hex: 0x5D7089),
            accent: choice.lightColor,
            accentSoft: choice.lightColor.opacity(0.12),
            green: Color(hex: 0x047857),
            orange: Color(hex: 0xB45309),
            red: Color(hex: 0xDC2626),
            purple: Color(hex: 0x6D28D9),
            cyan: Color(hex: 0x0E7490),
            chartGrid: Color(hex: 0xE3EBF5)
        )
    }
}

private struct PaletteEnvironmentKey: EnvironmentKey {
    static let defaultValue = Palette.make(dark: true, accent: .blue)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteEnvironmentKey.self] }
        set { self[PaletteEnvironmentKey.self] = newValue }
    }
}
