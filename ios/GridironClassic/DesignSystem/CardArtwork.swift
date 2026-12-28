import SwiftUI

// MARK: - 32 NFL Team Emblem Crest & 3D Helmet Artwork

public struct MMTeamCrest: View {
    public let abbr: String
    public let primaryHex: UInt32
    public let secondaryHex: UInt32
    public var size: CGFloat = 36

    public init(abbr: String, primaryHex: UInt32, secondaryHex: UInt32, size: CGFloat = 36) {
        self.abbr = abbr
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.size = size
    }

    public var body: some View {
        ZStack {
            ShieldShape()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: primaryHex), Color(hex: primaryHex).opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            ShieldShape()
                .stroke(Color(hex: secondaryHex), lineWidth: max(1.5, size * 0.06))

            // Diagonal team accent stripe
            Rectangle()
                .fill(Color(hex: secondaryHex).opacity(0.28))
                .frame(width: size * 0.25, height: size * 1.3)
                .rotationEffect(.degrees(22))
                .clipShape(ShieldShape())

            Text(abbr)
                .font(MMTheme.Typography.condensed(size * 0.36, weight: .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.75), radius: 1, y: 1)
        }
        .frame(width: size, height: size)
    }
}

public struct MMTeamHelmet: View {
    public let abbr: String
    public let primaryHex: UInt32
    public let secondaryHex: UInt32
    public var facingRight: Bool = true
    public var size: CGFloat = 96

    public init(abbr: String, primaryHex: UInt32, secondaryHex: UInt32, facingRight: Bool = true, size: CGFloat = 96) {
        self.abbr = abbr
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.facingRight = facingRight
        self.size = size
    }

    public var body: some View {
        ZStack {
            // Helmet Shell
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: primaryHex).opacity(0.95), Color(hex: primaryHex), .black.opacity(0.85)],
                        center: UnitPoint(x: facingRight ? 0.35 : 0.65, y: 0.3),
                        startRadius: 2,
                        endRadius: size * 0.6
                    )
                )
                .frame(width: size * 0.78, height: size * 0.74)
                .overlay(
                    // Center stripe
                    Capsule()
                        .fill(Color(hex: secondaryHex))
                        .frame(width: size * 0.14, height: size * 0.66)
                        .offset(x: facingRight ? -size * 0.08 : size * 0.08, y: -size * 0.06)
                )

            // Team Decal on side of shell
            Text(abbr)
                .font(MMTheme.Typography.condensed(size * 0.22, weight: .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 4)
                .background(Color(hex: secondaryHex).opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 2))
                .offset(x: facingRight ? -size * 0.10 : size * 0.10, y: -size * 0.04)

            // Facemask Bars
            VStack(spacing: size * 0.05) {
                Capsule().fill(Color(hex: secondaryHex)).frame(width: size * 0.28, height: size * 0.045)
                Capsule().fill(Color(hex: secondaryHex)).frame(width: size * 0.30, height: size * 0.045)
                Capsule().fill(Color(hex: secondaryHex)).frame(width: size * 0.24, height: size * 0.045)
            }
            .offset(x: facingRight ? size * 0.26 : -size * 0.26, y: size * 0.12)
        }
        .frame(width: size, height: size * 0.88)
    }
}

private struct ShieldShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: w * 0.10, y: h * 0.08))
        p.addLine(to: CGPoint(x: w * 0.90, y: h * 0.08))
        p.addLine(to: CGPoint(x: w * 0.90, y: h * 0.56))
        p.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.95), control: CGPoint(x: w * 0.88, y: h * 0.80))
        p.addQuadCurve(to: CGPoint(x: w * 0.10, y: h * 0.56), control: CGPoint(x: w * 0.12, y: h * 0.80))
        p.closeSubpath()
        return p
    }
}

// MARK: - Player Portrait / Action Cutout Artwork (Offline + Cached Photo Overlay)

public struct MMPlayerPortrait: View {
    public let jerseyNumber: Int
    public let position: String
    public let programName: String
    public let tier: MMCardTier
    public let primaryHex: UInt32
    public let secondaryHex: UInt32
    public let headshotUrl: String?

    public init(
        jerseyNumber: Int,
        position: String,
        programName: String,
        tier: MMCardTier,
        primaryHex: UInt32,
        secondaryHex: UInt32,
        headshotUrl: String? = nil
    ) {
        self.jerseyNumber = jerseyNumber
        self.position = position
        self.programName = programName
        self.tier = tier
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.headshotUrl = headshotUrl
    }

    public var body: some View {
        ZStack {
            // Program-themed spotlight gradient
            LinearGradient(
                colors: [
                    Color(hex: primaryHex).opacity(0.65),
                    tier.color.opacity(0.28),
                    MMTheme.Colors.bg
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Diagonal action stripes for Elite/Master/Themed cards
            if tier == .elite || tier == .master || programName.contains("Freeze") || programName.contains("Feared") {
                GeometryReader { geo in
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: geo.size.height * 0.72))
                        p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height * 0.22))
                        p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height * 0.42))
                        p.addLine(to: CGPoint(x: 0, y: geo.size.height * 0.92))
                        p.closeSubpath()
                    }
                    .fill(tier.color.opacity(0.25))
                }
            }

            // Detailed Uniformed Football Player Cutout (Helmet + Facemask + Shoulder Pads + Jersey + #)
            VStack(spacing: -4) {
                // Helmet
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.white.opacity(0.35), Color(hex: primaryHex), .black.opacity(0.8)],
                                center: .topLeading,
                                startRadius: 1,
                                endRadius: 18
                            )
                        )
                        .frame(width: 24, height: 24)
                    Rectangle()
                        .fill(Color(hex: secondaryHex))
                        .frame(width: 4, height: 22)
                    // Facemask cage
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(Color(hex: secondaryHex), lineWidth: 1.5)
                        .frame(width: 14, height: 9)
                        .offset(y: 6)
                }

                // Shoulder Pads & Jersey Torso with Authentic Jersey Number
                ZStack {
                    TorsoJerseyShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: primaryHex), Color(hex: primaryHex).opacity(0.82)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    TorsoJerseyShape()
                        .stroke(Color(hex: secondaryHex), lineWidth: 1.4)

                    // Shoulder stripes
                    HStack {
                        Rectangle().fill(Color(hex: secondaryHex)).frame(width: 4, height: 14)
                        Spacer()
                        Rectangle().fill(Color(hex: secondaryHex)).frame(width: 4, height: 14)
                    }
                    .padding(.horizontal, 6)
                    .offset(y: -14)

                    Text("\(jerseyNumber)")
                        .font(MMTheme.Typography.condensed(20, weight: .heavy))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.85), radius: 1, y: 1)
                        .offset(y: 2)
                }
                .frame(width: 58, height: 48)
            }
            .offset(y: -4)

            // Optional Real Cached Headshot Overlay when online
            if let urlStr = headshotUrl, let url = URL(string: urlStr) {
                AsyncImage(url: url) { phase in
                    if case let .success(image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipped()
                    }
                }
            }
        }
    }
}

private struct TorsoJerseyShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: w * 0.28, y: 0))
        p.addLine(to: CGPoint(x: w * 0.72, y: 0))
        p.addLine(to: CGPoint(x: w * 0.98, y: h * 0.28))
        p.addLine(to: CGPoint(x: w * 0.84, y: h * 0.48))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.44))
        p.addLine(to: CGPoint(x: w * 0.76, y: h))
        p.addLine(to: CGPoint(x: w * 0.24, y: h))
        p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.44))
        p.addLine(to: CGPoint(x: w * 0.16, y: h * 0.48))
        p.addLine(to: CGPoint(x: w * 0.02, y: h * 0.28))
        p.closeSubpath()
        return p
    }
}
