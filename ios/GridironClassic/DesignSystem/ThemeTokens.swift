import SwiftUI

/// Measured MM15/MM16 design tokens from 27 reference frames in `replica/screens/`.
/// Keep semantic role names fixed so `/replica-brand` only swaps values.
public enum MMTheme {
    public enum Colors {
        public static let bg = Color(hex: 0x0B0D10)
        public static let surface = Color(hex: 0x14171C)
        public static let surfaceRaised = Color(hex: 0x20252D)
        public static let border = Color(hex: 0x3A414D)
        public static let borderInput = Color(hex: 0x7A8394)

        // Silver/white modal frames (PLAYCALL / SELECT AN ACCOUNT / MY GAME REWARDS)
        public static let modalChrome = Color(hex: 0xE2E8F0)
        public static let onModalChrome = Color(hex: 0x0B0D10)

        public static let text = Color(hex: 0xF8FAFC)
        public static let textMuted = Color(hex: 0xA8B1C0)

        public static let accent = Color(hex: 0x0369A1)
        public static let onAccent = Color.white
        public static let accentText = Color(hex: 0x38BDF8)

        public static let danger = Color(hex: 0xDC2626)
        public static let onDanger = Color.white
        public static let dangerText = Color(hex: 0xF87171)

        public static let success = Color(hex: 0x15803D)
        public static let onSuccess = Color.white
        public static let successText = Color(hex: 0x4ADE80)

        public static let warning = Color(hex: 0xEAB308)
        public static let onWarning = Color(hex: 0x0B0D10)
        public static let warningText = Color(hex: 0xFACC15)

        public static let turf = Color(hex: 0x144827)
        public static let onTurf = Color(hex: 0xF8FAFC)

        // Mode Top-Bar 2pt Bottom Lines
        public static let modeEvents = Color(hex: 0xEAB308)
        public static let modeH2H = Color(hex: 0xDC2626)
        public static let modeSeason = Color(hex: 0x22C55E)
        public static let modeLeagues = Color(hex: 0x38BDF8)

        // Passing Icon Rings (Y, X, B, A, LB)
        public static let passY = Color(hex: 0xFACC15)
        public static let passX = Color(hex: 0x38BDF8)
        public static let passB = Color(hex: 0xF87171)
        public static let passA = Color(hex: 0x4ADE80)
        public static let passLB = Color(hex: 0xFB923C)

        // Card Tier Colors
        public static let tierBronze = Color(hex: 0xB87333)
        public static let tierSilver = Color(hex: 0xCBD5E1)
        public static let tierGold = Color(hex: 0xEAB308)
        public static let tierElite = Color(hex: 0xDC2626)
        public static let tierMaster = Color(hex: 0xA855F7)

        public static let gunmetalGradient = LinearGradient(
            colors: [Color(hex: 0x2B3038), Color(hex: 0x14171C)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    public enum Radius {
        public static let sm: CGFloat = 2
        public static let md: CGFloat = 3
        public static let lg: CGFloat = 6
    }

    public enum Layout {
        public static let hudHeight: CGFloat = 46
        public static let subNavHeight: CGFloat = 36
        public static let sidebarWidth: CGFloat = 216
        public static let touchTargetMin: CGFloat = 44
    }

    public enum Typography {
        public static func condensed(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
            .system(size: size, weight: weight, design: .default)
        }

        public static func mono(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
            .system(size: size, weight: weight, design: .monospaced)
        }
    }
}

public enum MMCardTier: String, CaseIterable, Codable, Hashable, Sendable {
    case bronze, silver, gold, elite, master

    public var color: Color {
        switch self {
        case .bronze: return MMTheme.Colors.tierBronze
        case .silver: return MMTheme.Colors.tierSilver
        case .gold: return MMTheme.Colors.tierGold
        case .elite: return MMTheme.Colors.tierElite
        case .master: return MMTheme.Colors.tierMaster
        }
    }
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
