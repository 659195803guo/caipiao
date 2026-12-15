import SwiftUI

public enum ThemeModePreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "瑞士冰灰 (浅色)"
        case .dark: return "极夜 OLED (深色)"
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Neo-Fintech Bento + 实体票根设计系统（基于 ck/ 7组参考图提炼）
public enum AppTheme {
    // 语义核心色（克制用色：90% 界面保持高级无彩色体系）
    public static let redBallTop = Color(hex: 0xFF6B6B)
    public static let redBallMid = Color(hex: 0xEF4444)
    public static let redBallDeep = Color(hex: 0xB91C1C)

    public static let blueBallTop = Color(hex: 0x60A5FA)
    public static let blueBallMid = Color(hex: 0x3B82F6)
    public static let blueBallDeep = Color(hex: 0x1D4ED8)

    public static let emerald = Color(hex: 0x10B981)
    public static let emeraldSoft = Color(hex: 0x10B981).opacity(0.14)
    public static let amber = Color(hex: 0xF59E0B)
    public static let obsidian = Color(hex: 0x111315)
    public static let obsidianSecondary = Color(hex: 0x1B1F24)

    public static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x0B0D0F) : Color(hex: 0xF3F4F6)
    }

    public static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x16191D) : Color.white
    }

    public static func cardElevated(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x1E2228) : Color(hex: 0xF8FAFC)
    }

    public static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color(hex: 0xE5E7EB)
    }

    public static func textPrimary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xF9FAFB) : Color(hex: 0x111315)
    }

    public static func textSecondary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x9CA3AF) : Color(hex: 0x6B7280)
    }

    public static func heroBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x15181C) : obsidian
    }

    public static func primaryCTA(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white : obsidian
    }

    public static func primaryCTAForeground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? obsidian : Color.white
    }

    // 统一大圆角尺寸
    public static let cardRadius: CGFloat = 26
    public static let innerRadius: CGFloat = 18
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

public struct BentoCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var isHero: Bool = false
    var padding: CGFloat = 18

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                    .fill(isHero ? AppTheme.heroBackground(scheme) : AppTheme.card(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                    .strokeBorder(
                        isHero ? Color.white.opacity(0.08) : AppTheme.border(scheme),
                        lineWidth: scheme == .dark ? 0.6 : 1.0
                    )
            )
            .shadow(
                color: scheme == .dark ? .clear : Color.black.opacity(isHero ? 0.14 : 0.03),
                radius: isHero ? 16 : 10,
                x: 0,
                y: isHero ? 8 : 3
            )
    }
}

public extension View {
    func bentoCard(hero: Bool = false, padding: CGFloat = 18) -> some View {
        modifier(BentoCardModifier(isHero: hero, padding: padding))
    }

    func monoNumeric() -> some View {
        self.fontDesign(.rounded).monospacedDigit()
    }
}

public enum Haptics {
    @MainActor
    public static func light() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }

    @MainActor
    public static func medium() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }

    @MainActor
    public static func selection() {
        #if os(iOS)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    @MainActor
    public static func success() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }
}
