import SwiftUI

// MARK: - Gunmetal Metallic & Light-Framed Buttons

public enum MMButtonVariant {
    case metallic(underline: Color?)
    case primary
    case success
    case danger
    case lightFramed(underline: Color?)
    case ghost
}

public struct MMButton: View {
    let title: String
    var variant: MMButtonVariant = .metallic(underline: nil)
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    public init(
        _ title: String,
        variant: MMButtonVariant = .metallic(underline: nil),
        isLoading: Bool = false,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                HStack(spacing: 6) {
                    if isLoading {
                        ProgressView()
                            .tint(foregroundColor)
                            .scaleEffect(0.8)
                    }
                    Text(title.uppercased())
                        .font(MMTheme.Typography.condensed(13, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(foregroundColor)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(backgroundView)
                .overlay(
                    RoundedRectangle(cornerRadius: MMTheme.Radius.sm)
                        .stroke(borderColor, lineWidth: 1)
                )

                if case let .metallic(underline) = variant, let underline {
                    Rectangle().fill(underline).frame(height: 2.5)
                } else if case let .lightFramed(underline) = variant, let underline {
                    Rectangle().fill(underline).frame(height: 2.5)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: MMTheme.Radius.sm))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || isLoading)
        .opacity(isDisabled ? 0.45 : 1.0)
        .accessibilityLabel(title)
    }

    private var foregroundColor: Color {
        switch variant {
        case .metallic, .ghost: return MMTheme.Colors.text
        case .lightFramed: return MMTheme.Colors.onModalChrome
        case .primary: return MMTheme.Colors.onAccent
        case .success: return MMTheme.Colors.onSuccess
        case .danger: return MMTheme.Colors.onDanger
        }
    }

    private var borderColor: Color {
        if case .lightFramed = variant { return MMTheme.Colors.borderInput }
        return MMTheme.Colors.border
    }

    @ViewBuilder
    private var backgroundView: some View {
        switch variant {
        case .metallic: MMTheme.Colors.gunmetalGradient
        case .lightFramed: MMTheme.Colors.modalChrome
        case .primary: MMTheme.Colors.accent
        case .success: MMTheme.Colors.success
        case .danger: MMTheme.Colors.danger
        case .ghost: Color.clear
        }
    }
}

// MARK: - Top Gunmetal Resource HUD with Mode-Colored 2pt Underline

public struct MMTopResourceHUD: View {
    let title: String
    let showBack: Bool
    let modeColor: Color
    let staminaCur: Int
    let staminaMax: Int
    let staminaTimer: String?
    let coins: Int
    let cash: Int
    let onNavTap: () -> Void

    public init(
        title: String,
        showBack: Bool = false,
        modeColor: Color = MMTheme.Colors.border,
        staminaCur: Int,
        staminaMax: Int,
        staminaTimer: String? = nil,
        coins: Int,
        cash: Int,
        onNavTap: @escaping () -> Void
    ) {
        self.title = title
        self.showBack = showBack
        self.modeColor = modeColor
        self.staminaCur = staminaCur
        self.staminaMax = staminaMax
        self.staminaTimer = staminaTimer
        self.coins = coins
        self.cash = cash
        self.onNavTap = onNavTap
    }

    public var body: some View {
        HStack(spacing: 12) {
            Button(action: onNavTap) {
                Image(systemName: showBack ? "arrow.left" : "line.3.horizontal")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
                    .frame(width: 40, height: 38)
            }
            .accessibilityLabel(showBack ? "Back" : "Navigation menu")

            Text(title.uppercased())
                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)

            Spacer()

            // Stamina Bar + Countdown Pill
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(MMTheme.Colors.warningText)
                    Text("STAMINA")
                        .font(MMTheme.Typography.condensed(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Spacer()
                    Text("\(staminaCur)/\(staminaMax)")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(MMTheme.Colors.bg)
                        Rectangle()
                            .fill(MMTheme.Colors.warning)
                            .frame(width: geo.size.width * min(1, CGFloat(staminaCur) / CGFloat(max(1, staminaMax))))
                    }
                }
                .frame(height: 4)

                if let staminaTimer, staminaCur < staminaMax {
                    Text(staminaTimer)
                        .font(MMTheme.Typography.mono(8, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .frame(width: 118)

            // Coins
            HStack(spacing: 5) {
                Circle()
                    .fill(MMTheme.Colors.warning)
                    .frame(width: 17, height: 17)
                    .overlay(Text("C").font(MMTheme.Typography.mono(9)).foregroundStyle(MMTheme.Colors.onWarning))
                VStack(alignment: .leading, spacing: 0) {
                    Text("COINS")
                        .font(MMTheme.Typography.condensed(8, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Text(coins.formatted())
                        .font(MMTheme.Typography.mono(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                }
            }

            // Cash
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(MMTheme.Colors.success)
                    .frame(width: 19, height: 13)
                    .overlay(Text("$").font(MMTheme.Typography.mono(9)).foregroundStyle(MMTheme.Colors.onSuccess))
                VStack(alignment: .leading, spacing: 0) {
                    Text("CASH")
                        .font(MMTheme.Typography.condensed(8, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Text(cash.formatted())
                        .font(MMTheme.Typography.mono(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.successText)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: MMTheme.Layout.hudHeight)
        .background(MMTheme.Colors.gunmetalGradient)
        .overlay(alignment: .bottom) {
            Rectangle().fill(modeColor).frame(height: 2)
        }
    }
}

// MARK: - Sharp MM16 Player Card (with Uniformed Player Picture + Team Crest)

public struct MMPlayerCard: View {
    public let firstName: String
    public let lastName: String
    public let position: String
    public let ovr: Int
    public let tier: MMCardTier
    public var teamAbbr: String = "NFL"
    public var jerseyNumber: Int = 13
    public var programName: String = "Base"
    public var primaryHex: UInt32 = 0x1E293B
    public var secondaryHex: UInt32 = 0x94A3B8
    public var headshotUrl: String? = nil
    public var showHighUpgrade: Bool = false

    public init(
        firstName: String,
        lastName: String,
        position: String,
        ovr: Int,
        tier: MMCardTier,
        teamAbbr: String = "NFL",
        jerseyNumber: Int = 13,
        programName: String = "Base",
        primaryHex: UInt32 = 0x1E293B,
        secondaryHex: UInt32 = 0x94A3B8,
        headshotUrl: String? = nil,
        showHighUpgrade: Bool = false
    ) {
        self.firstName = firstName
        self.lastName = lastName
        self.position = position
        self.ovr = ovr
        self.tier = tier
        self.teamAbbr = teamAbbr
        self.jerseyNumber = jerseyNumber
        self.programName = programName
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.headshotUrl = headshotUrl
        self.showHighUpgrade = showHighUpgrade
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            MMPlayerPortrait(
                jerseyNumber: jerseyNumber,
                position: position,
                programName: programName,
                tier: tier,
                primaryHex: primaryHex,
                secondaryHex: secondaryHex,
                headshotUrl: headshotUrl
            )

            // Top-Left Team Crest & Top-Right OVR + POS
            VStack {
                HStack(alignment: .top) {
                    MMTeamCrest(
                        abbr: teamAbbr,
                        primaryHex: primaryHex,
                        secondaryHex: secondaryHex,
                        size: 20
                    )
                    Spacer()
                    VStack(alignment: .trailing, spacing: -2) {
                        Text("\(ovr)")
                            .font(MMTheme.Typography.condensed(18, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                            .shadow(color: .black, radius: 2)
                        Text(position.uppercased())
                            .font(MMTheme.Typography.condensed(10, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                            .shadow(color: .black, radius: 1)
                    }
                }
                Spacer()
            }
            .padding(5)

            // Bottom Nameplate + 4 Tier Pips
            VStack(spacing: 0) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: -1) {
                        Text(firstName.uppercased())
                            .font(MMTheme.Typography.condensed(8, weight: .bold))
                            .foregroundStyle(tier.color)
                            .lineLimit(1)
                        Text(lastName.uppercased())
                            .font(MMTheme.Typography.condensed(11, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    VStack(spacing: 2) {
                        ForEach(0..<4, id: \.self) { idx in
                            Rectangle()
                                .fill(idx >= (4 - tierPipCount) ? tier.color : MMTheme.Colors.border)
                                .frame(width: 3, height: 3)
                        }
                    }
                }
                .padding(.horizontal, 5)
                .padding(.vertical, 4)
                .background(MMTheme.Colors.bg.opacity(0.92))

                Rectangle()
                    .fill(tier.color)
                    .frame(height: 3)
            }

            if showHighUpgrade {
                VStack(spacing: 1) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.successText)
                    Text("HIGH")
                        .font(MMTheme.Typography.condensed(8, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)
                }
                .padding(4)
                .background(MMTheme.Colors.turf)
                .overlay(Rectangle().stroke(MMTheme.Colors.successText, lineWidth: 1))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.bottom, 26)
                .padding(.trailing, 3)
            }
        }
        .frame(width: 84, height: 116)
        .clipShape(RoundedRectangle(cornerRadius: MMTheme.Radius.sm))
        .overlay(
            RoundedRectangle(cornerRadius: MMTheme.Radius.sm)
                .stroke(MMTheme.Colors.border, lineWidth: 1.2)
        )
        .shadow(color: .black.opacity(0.65), radius: 5, y: 3)
    }

    private var tierPipCount: Int {
        switch tier {
        case .bronze: return 1
        case .silver: return 2
        case .gold: return 3
        case .elite, .master: return 4
        }
    }
}

// MARK: - Fan-Wedge Swipe Kicking Meter (S22-kicking-meter.png)

public struct MMFanKickMeter: View {
    public let aimAngleDegrees: Double // -32..+32
    public let powerFill: Double       // 0..1

    public init(aimAngleDegrees: Double, powerFill: Double) {
        self.aimAngleDegrees = aimAngleDegrees
        self.powerFill = powerFill
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            FanWedgeShape()
                .fill(MMTheme.Colors.bg.opacity(0.58))
            FanWedgeShape()
                .fill(
                    RadialGradient(
                        colors: [MMTheme.Colors.success.opacity(0.4), MMTheme.Colors.successText.opacity(0.82)],
                        center: .bottom,
                        startRadius: 6,
                        endRadius: 150
                    )
                )
                .scaleEffect(x: max(0.05, powerFill), y: max(0.05, powerFill), anchor: .bottom)
                .clipShape(FanWedgeShape())
            FanWedgeShape()
                .stroke(MMTheme.Colors.modalChrome, lineWidth: 2)

            // Sweeping Needle + Football Tip
            VStack(spacing: 2) {
                Capsule()
                    .fill(MMTheme.Colors.modalChrome)
                    .frame(width: 14, height: 22)
                    .overlay(Text("╪").font(.system(size: 10, weight: .bold)).foregroundStyle(MMTheme.Colors.onModalChrome))
                Rectangle()
                    .fill(Color.white)
                    .frame(width: 3, height: 112)
            }
            .rotationEffect(.degrees(aimAngleDegrees), anchor: .bottom)
        }
        .frame(width: 220, height: 130)
    }
}

private struct FanWedgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let apex = CGPoint(x: rect.midX, y: rect.maxY)
        p.move(to: apex)
        p.addArc(
            center: apex,
            radius: rect.height * 0.92,
            startAngle: .degrees(-135),
            endAngle: .degrees(-45),
            clockwise: false
        )
        p.closeSubpath()
        return p
    }
}
