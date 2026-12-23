import SwiftUI

struct Card<Content: View>: View {
    @Environment(\.palette) private var palette
    let title: String?
    let icon: String?
    let fillHeight: Bool
    let content: Content

    init(_ title: String? = nil, icon: String? = nil, fillHeight: Bool = false, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.fillHeight = fillHeight
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title = title {
                HStack(spacing: 7) {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(palette.accent)
                    }
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Spacer(minLength: 0)
                }
            }
            content
        }
        .padding(15)
        .frame(maxWidth: .infinity, maxHeight: fillHeight ? .infinity : nil, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(palette.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(palette.stroke, lineWidth: 1)
                )
        )
    }
}

struct Pill: View {
    let text: String
    let color: Color
    var filled: Bool = false

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(filled ? Color.white : color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule(style: .continuous)
                    .fill(filled ? color : color.opacity(0.14))
                    .overlay(Capsule(style: .continuous).stroke(color.opacity(filled ? 0 : 0.25), lineWidth: 0.6))
            )
    }
}

struct InfoRow: View {
    @Environment(\.palette) private var palette
    let label: String
    let value: String
    var valueColor: Color? = nil
    var mono: Bool = true

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(palette.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(mono ? .system(size: 12, weight: .semibold, design: .monospaced) : .system(size: 12, weight: .semibold))
                .foregroundStyle(valueColor ?? palette.textPrimary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}

/// 270° 环形仪表，带圆角端点与中心读数。
struct RingGauge: View {
    let fraction: Double
    let color: Color
    var track: Color
    let size: CGFloat
    let lineWidth: CGFloat
    let value: String
    let unit: String
    var caption: String? = nil
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(track, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(135))
            Circle()
                .trim(from: 0, to: 0.75 * min(1, max(0, fraction)))
                .stroke(
                    AngularGradient(colors: [color.opacity(0.55), color],
                                    center: .center, startAngle: .degrees(0), endAngle: .degrees(270)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(135))
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.system(size: size * 0.25, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.textPrimary)
                        .monospacedDigit()
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.system(size: size * 0.095, weight: .semibold))
                            .foregroundStyle(palette.textSecondary)
                    }
                }
                if let caption = caption {
                    Text(caption)
                        .font(.system(size: max(9, size * 0.075)))
                        .foregroundStyle(palette.textTertiary)
                        .padding(.top, 1)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

/// 折线趋势图，自动处理 nil（断点）并在右侧/底部留白。
struct Sparkline: View {
    let values: [Double?]
    let color: Color
    var lineWidth: CGFloat = 1.6
    var showsArea: Bool = true
    var fixedMin: Double? = nil
    var fixedMax: Double? = nil
    var gridLines: Int = 3
    var gridColor: Color = Color.white.opacity(0.06)

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let valid = values.compactMap { $0 }
            if valid.count < 2 {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height - 1))
                    path.addLine(to: CGPoint(x: size.width, y: size.height - 1))
                }
                .stroke(color.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            } else {
                let lo = fixedMin ?? (valid.min() ?? 0)
                let hiRaw = fixedMax ?? (valid.max() ?? 1)
                let hi = hiRaw > lo ? hiRaw : lo + 1
                let stepX = values.count > 1 ? size.width / CGFloat(values.count - 1) : 0
                let points: [CGPoint?] = values.enumerated().map { idx, value in
                    guard let value = value else { return nil }
                    let clamped = min(hi, max(lo, value))
                    let y = size.height - CGFloat((clamped - lo) / (hi - lo)) * size.height
                    return CGPoint(x: CGFloat(idx) * stepX, y: y)
                }
                let linePath = Path { path in
                    var started = false
                    for point in points {
                        guard let point = point else { started = false; continue }
                        if started {
                            path.addLine(to: point)
                        } else {
                            path.move(to: point)
                            started = true
                        }
                    }
                }
                let areaPath = Path { path in
                    guard let first = points.compactMap({ $0 }).first,
                          let last = points.compactMap({ $0 }).last else { return }
                    path.move(to: CGPoint(x: first.x, y: size.height))
                    var started = false
                    for point in points {
                        guard let point = point else { continue }
                        if started { path.addLine(to: point) } else { path.move(to: point); started = true }
                    }
                    path.addLine(to: CGPoint(x: last.x, y: size.height))
                    path.closeSubpath()
                }
                ZStack {
                    if gridLines > 0 {
                        ForEach(0..<gridLines, id: \.self) { i in
                            let y = size.height * CGFloat(i) / CGFloat(max(1, gridLines))
                            Path { p in
                                p.move(to: CGPoint(x: 0, y: y))
                                p.addLine(to: CGPoint(x: size.width, y: y))
                            }
                            .stroke(gridColor, lineWidth: 0.6)
                        }
                    }
                    if showsArea {
                        areaPath
                            .fill(
                                LinearGradient(colors: [color.opacity(0.28), color.opacity(0.0)],
                                               startPoint: .top, endPoint: .bottom)
                            )
                    }
                    linePath
                        .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }
}

/// 每核心负载柱状图。
struct CoreBars: View {
    let values: [Double]
    let color: Color
    var track: Color

    var body: some View {
        GeometryReader { geo in
            let count = max(1, values.count)
            let spacing: CGFloat = 4
            let barWidth = max(3, (geo.size.width - spacing * CGFloat(count - 1)) / CGFloat(count))
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(track)
                            .frame(width: barWidth, height: geo.size.height)
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(value > 0.85 ? Color.red : color)
                            .frame(width: barWidth, height: max(2, geo.size.height * CGFloat(min(1, max(0, value)))))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: compact ? 12 : 13, weight: .semibold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, compact ? 12 : 16)
            .padding(.vertical, compact ? 6 : 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(color.opacity(configuration.isPressed ? 0.75 : 1))
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var textColor: Color
    var borderColor: Color
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: compact ? 12 : 13, weight: .medium))
            .foregroundStyle(textColor.opacity(configuration.isPressed ? 0.7 : 1))
            .padding(.horizontal, compact ? 11 : 14)
            .padding(.vertical, compact ? 6 : 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(borderColor.opacity(configuration.isPressed ? 0.16 : 0.08))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(borderColor.opacity(0.35), lineWidth: 1))
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}
