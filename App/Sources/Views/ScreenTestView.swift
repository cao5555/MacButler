import SwiftUI
import AppKit

// MARK: - 颜色序列

struct ScreenTestColor: Identifiable, Hashable {
    let id: Int
    let name: String
    let hex: UInt32
    let note: String

    var hexString: String { String(format: "#%06X", hex) }

    var nsColor: NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255.0,
                green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                blue: CGFloat(hex & 0xFF) / 255.0,
                alpha: 1.0)
    }

    /// 数字键 1–9 对应索引 0–8，数字键 0 对应索引 9。
    var shortcutKey: String { id == 9 ? "0" : "\(id + 1)" }

    static let all: [ScreenTestColor] = [
        ScreenTestColor(id: 0, name: "纯黑", hex: 0x000000, note: "检查亮点、漏光与背光不均"),
        ScreenTestColor(id: 1, name: "纯白", hex: 0xFFFFFF, note: "检查暗点、灰尘、色斑与发黄"),
        ScreenTestColor(id: 2, name: "纯红", hex: 0xFF0000, note: "检查红色子像素"),
        ScreenTestColor(id: 3, name: "纯绿", hex: 0x00FF00, note: "检查绿色子像素"),
        ScreenTestColor(id: 4, name: "纯蓝", hex: 0x0000FF, note: "检查蓝色子像素"),
        ScreenTestColor(id: 5, name: "纯青", hex: 0x00FFFF, note: "红 + 绿子像素混合检查"),
        ScreenTestColor(id: 6, name: "纯品红", hex: 0xFF00FF, note: "红 + 蓝子像素混合检查"),
        ScreenTestColor(id: 7, name: "纯黄", hex: 0xFFFF00, note: "绿 + 蓝子像素混合检查"),
        ScreenTestColor(id: 8, name: "中灰", hex: 0x808080, note: "检查亮度均匀性与色温"),
        ScreenTestColor(id: 9, name: "深灰", hex: 0x202020, note: "低亮度下检查漏光与残影")
    ]
}

// MARK: - 全屏检测窗口

final class ScreenTestWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class ScreenTestCanvasView: NSView {
    weak var controller: ScreenTestController?
    private var currentColor: NSColor = .black

    override var isOpaque: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func makeBackingLayer() -> CALayer {
        let layer = super.makeBackingLayer()
        layer.backgroundColor = currentColor.cgColor
        return layer
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        wantsLayer = true
        layer?.backgroundColor = currentColor.cgColor
    }

    func apply(_ color: ScreenTestColor) {
        currentColor = color.nsColor
        wantsLayer = true
        layer?.backgroundColor = currentColor.cgColor
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        currentColor.setFill()
        dirtyRect.fill()
    }

    override func keyDown(with event: NSEvent) {
        guard let controller = controller else { return }
        if event.modifierFlags.contains(.command) {
            if event.charactersIgnoringModifiers?.lowercased() == "q" {
                NSApp.terminate(nil)
            }
            return
        }
        switch event.keyCode {
        case 53: controller.stop()                 // Esc
        case 49, 124, 125: controller.next()       // 空格 / → / ↓
        case 123, 126: controller.previous()       // ← / ↑
        default:
            if let characters = event.charactersIgnoringModifiers, let digit = Int(characters),
               digit >= 0, digit <= 9 {
                let index = digit == 0 ? 9 : digit - 1
                controller.jump(to: index)
            }
        }
    }

    override func mouseDown(with event: NSEvent) {
        controller?.next()
    }

    override func rightMouseDown(with event: NSEvent) {
        controller?.previous()
    }

    override func otherMouseDown(with event: NSEvent) {
        controller?.next()
    }

    override func scrollWheel(with event: NSEvent) {
        if event.scrollingDeltaY > 0 {
            controller?.previous()
        } else if event.scrollingDeltaY < 0 {
            controller?.next()
        }
    }
}

final class ScreenTestController: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var currentIndex = 0
    @Published private(set) var lastMessage = ""

    private var window: ScreenTestWindow?
    private var activity: NSObjectProtocol?

    func start(screenIndex: Int, startColorIndex: Int) {
        stop()
        let screens = NSScreen.screens
        guard !screens.isEmpty else {
            lastMessage = "未检测到可用显示器"
            return
        }
        let safeScreenIndex = min(max(0, screenIndex), screens.count - 1)
        let target = screens[safeScreenIndex]
        currentIndex = min(max(0, startColorIndex), ScreenTestColor.all.count - 1)

        let testWindow = ScreenTestWindow(contentRect: target.frame, styleMask: [.borderless],
                                          backing: .buffered, defer: false, screen: target)
        testWindow.level = .screenSaver
        testWindow.isOpaque = true
        testWindow.backgroundColor = .black
        testWindow.hasShadow = false
        testWindow.isReleasedWhenClosed = false
        testWindow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        testWindow.setFrame(target.frame, display: true)

        let canvas = ScreenTestCanvasView(frame: NSRect(origin: .zero, size: target.frame.size))
        canvas.autoresizingMask = [.width, .height]
        canvas.controller = self
        canvas.apply(ScreenTestColor.all[currentIndex])
        testWindow.contentView = canvas
        testWindow.makeKeyAndOrderFront(nil)
        testWindow.makeFirstResponder(canvas)
        NSApp.activate(ignoringOtherApps: true)

        window = testWindow
        isRunning = true
        lastMessage = "检测中 · \(ScreenTestColor.all[currentIndex].name)"
        NSCursor.hide()
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiated, .idleDisplaySleepDisabled, .idleSystemSleepDisabled],
            reason: "屏幕坏点检测进行中，阻止显示器与系统休眠"
        )
    }

    func next() {
        step(1)
    }

    func previous() {
        step(-1)
    }

    func jump(to index: Int) {
        guard isRunning, index >= 0, index < ScreenTestColor.all.count else { return }
        currentIndex = index
        presentCurrentColor()
    }

    private func step(_ delta: Int) {
        guard isRunning else { return }
        let count = ScreenTestColor.all.count
        currentIndex = (currentIndex + delta + count) % count
        presentCurrentColor()
    }

    private func presentCurrentColor() {
        let color = ScreenTestColor.all[currentIndex]
        (window?.contentView as? ScreenTestCanvasView)?.apply(color)
        lastMessage = "检测中 · \(color.name)"
    }

    func stop() {
        guard isRunning || window != nil else { return }
        let closing = window
        window = nil
        isRunning = false
        lastMessage = "已退出全屏检测"
        closing?.orderOut(nil)
        NSCursor.unhide()
        if let activity = activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
        if let main = NSApp.windows.first(where: { $0 !== closing && $0.isVisible && $0.canBecomeKey }) {
            main.makeKeyAndOrderFront(nil)
        }
    }
}

// MARK: - 页面

struct ScreenTestView: View {
    @Environment(\.palette) private var palette
    @StateObject private var controller = ScreenTestController()
    @State private var selectedScreen = 0
    @State private var screenOptions: [ScreenOption] = []

    struct ScreenOption: Identifiable {
        let id: Int
        let label: String
    }

    var body: some View {
        let options = currentScreenOptions()
        let safeScreen = min(max(0, selectedScreen), max(0, options.count - 1))
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                startCard(options: options, safeScreen: safeScreen)
                swatchCard(safeScreen: safeScreen)
                HStack(alignment: .top, spacing: 14) {
                    keysCard
                        .frame(maxWidth: .infinity)
                    notesCard
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .onAppear {
            screenOptions = currentScreenOptions()
            if let raw = ProcessInfo.processInfo.environment["MACBUTLER_SCREENTEST_START"],
               let index = Int(raw) {
                controller.start(screenIndex: safeScreenIndex(),
                                 startColorIndex: min(max(0, index), ScreenTestColor.all.count - 1))
            }
        }
    }

    private func currentScreenOptions() -> [ScreenOption] {
        NSScreen.screens.enumerated().map { index, screen in
            let size = "\(Int(screen.frame.width))×\(Int(screen.frame.height))"
            let scale = screen.backingScaleFactor
            let role = index == 0 ? "主显示器" : "显示器 \(index + 1)"
            return ScreenOption(id: index, label: "\(role) · \(screen.localizedName) · \(size) @\(Int(scale))x")
        }
    }

    private func safeScreenIndex() -> Int {
        let count = NSScreen.screens.count
        guard count > 0 else { return 0 }
        return min(max(0, selectedScreen), count - 1)
    }

    // MARK: 顶部开始卡片

    private func startCard(options: [ScreenOption], safeScreen: Int) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(palette.accentSoft)
                            .frame(width: 42, height: 42)
                        Image(systemName: "display")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(palette.accent)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("全屏纯色坏点检测")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(palette.textPrimary)
                        Text("依次全屏显示纯黑、纯白、RGB / CMY 纯色与两档灰阶，用于检查亮点、暗点、子像素缺陷、漏光、灰尘与亮度均匀性。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 10)
                    if options.count > 1 {
                        Picker("检测屏幕", selection: $selectedScreen) {
                            ForEach(options) { option in
                                Text(option.label).tag(option.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(width: 280)
                    }
                    Button(controller.isRunning ? "检测进行中…" : "全屏开始检测（从纯黑开始）") {
                        controller.start(screenIndex: safeScreen, startColorIndex: 0)
                    }
                    .buttonStyle(PrimaryButtonStyle(color: palette.accent))
                    .disabled(controller.isRunning)
                }
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textTertiary)
                    Text(options.isEmpty ? "未检测到显示器" : "当前目标：\(options[safeScreen].label) · 进入后按 Esc 退出，空格 / 鼠标左键切换下一色")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textTertiary)
                        .lineLimit(1)
                    Spacer()
                    if !controller.lastMessage.isEmpty {
                        Pill(text: controller.lastMessage,
                             color: controller.isRunning ? palette.green : palette.textSecondary)
                    }
                }
            }
        }
    }

    // MARK: 颜色色块

    private func swatchCard(safeScreen: Int) -> some View {
        Card("颜色序列（点击任一色块直接全屏进入）", icon: "paintpalette") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 152), spacing: 12)], alignment: .leading, spacing: 12) {
                ForEach(ScreenTestColor.all) { color in
                    Button {
                        controller.start(screenIndex: safeScreen, startColorIndex: color.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(Color(hex: color.hex))
                                .frame(height: 72)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(palette.stroke.opacity(0.9), lineWidth: 1)
                                )
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(color.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Spacer(minLength: 4)
                                Text("键 \(color.shortcutKey)")
                                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(palette.textTertiary)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(RoundedRectangle(cornerRadius: 4).fill(palette.cardRaised))
                            }
                            Text(color.hexString)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(palette.textTertiary)
                            Text(color.note)
                                .font(.system(size: 10.5))
                                .foregroundStyle(palette.textSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.card)
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(palette.stroke.opacity(0.7), lineWidth: 1))
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: 操作方式

    private var keysCard: some View {
        Card("全屏按键与鼠标操作", icon: "keyboard") {
            VStack(alignment: .leading, spacing: 8) {
                keyRow(["Esc"], "退出全屏检测，恢复桌面与鼠标指针")
                keyRow(["空格", "→", "↓"], "切换到下一个颜色")
                keyRow(["←", "↑"], "返回上一个颜色")
                keyRow(["1–9", "0"], "直接跳到第 1–9 个 / 第 10 个颜色")
                keyRow(["左键"], "鼠标左键 / 中键：下一色（右键：上一色，滚轮上下也可切换）")
                keyRow(["⌘Q"], "退出 Mac管家")
            }
        }
    }

    private func keyRow(_ keys: [String], _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.textPrimary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(palette.cardRaised)
                                .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .stroke(palette.stroke, lineWidth: 1))
                        )
                }
            }
            .frame(width: 122, alignment: .leading)
            Text(detail)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var notesCard: some View {
        Card("说明与注意事项", icon: "info.circle") {
            VStack(alignment: .leading, spacing: 6) {
                Text("· 检测窗口为覆盖所选显示器的无边框全屏窗口，不修改系统分辨率、亮度或任何显示设置；退出后立即恢复桌面。")
                Text("· 检测期间会隐藏鼠标指针，并临时阻止显示器与系统休眠；退出时自动恢复。")
                Text("· 多显示器时可在上方选择要检测的屏幕，建议逐块检查。纯黑与深灰重点看亮点、漏光与残影，纯白重点看暗点与灰尘，RGB / CMY 分别检查各子像素。")
                Text("· OLED 屏幕长时间显示纯白或高亮纯色可能留下短暂残影，建议每个颜色停留 5–10 秒并尽快切换；发现异常像素可截图或换角度复核。")
                Text("· 本工具只做显示，不读取屏幕像素也不进行任何修复操作。")
            }
            .font(.system(size: 11.5))
            .foregroundStyle(palette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
