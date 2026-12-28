import SwiftUI

// MARK: - Gunmetal Metallic Button (BEST LINEUP / VIEW ITEMS / SEARCH / SELL)

public enum MMButtonVariant {
    case metallic(underline: Color?)
    case primary
    case success
    case danger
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
                        .stroke(MMTheme.Colors.border, lineWidth: 1)
                )

                if case let .metallic(underline) = variant, let underline {
                    Rectangle()
                        .fill(underline)
                        .frame(height: 2.5)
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
        case .primary: return MMTheme.Colors.onAccent
        case .success: return MMTheme.Colors.onSuccess
        case .danger: return MMTheme.Colors.onDanger
        }
    }

    @ViewBuilder
    private var backgroundView: some View {
        switch variant {
        case .metallic: MMTheme.Colors.gunmetalGradient
        case .primary: MMTheme.Colors.accent
        case .success: MMTheme.Colors.success
        case .danger: MMTheme.Colors.danger
        case .ghost: Color.clear
        }
    }
}

// MARK: - Top Gunmetal Resource HUD

public struct MMTopResourceHUD: View {
    let title: String
    let showBack: Bool
    let staminaCur: Int
    let staminaMax: Int
    let coins: Int
    let cash: Int
    let onNavTap: () -> Void

    public init(
        title: String,
        showBack: Bool = false,
        staminaCur: Int,
        staminaMax: Int,
        coins: Int,
        cash: Int,
        onNavTap: @escaping () -> Void
    ) {
        self.title = title
        self.showBack = showBack
        self.staminaCur = staminaCur
        self.staminaMax = staminaMax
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
                    .frame(width: 44, height: 38)
            }
            .accessibilityLabel(showBack ? "Back" : "Navigation menu")

            Text(title.uppercased())
                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)

            Spacer()

            // Stamina Bar
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(MMTheme.Colors.warningText)
                    Text("STAMINA")
                        .font(MMTheme.Typography.condensed(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Spacer()
                    Text("\(staminaCur)/\(staminaMax)")
                        .font(MMTheme.Typography.mono(11, weight: .bold))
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
            }
            .frame(width: 124)

            // Coins
            HStack(spacing: 6) {
                Circle()
                    .fill(MMTheme.Colors.warning)
                    .frame(width: 18, height: 18)
                    .overlay(Text("C").font(MMTheme.Typography.mono(10)).foregroundStyle(MMTheme.Colors.onWarning))
                VStack(alignment: .leading, spacing: 0) {
                    Text("COINS")
                        .font(MMTheme.Typography.condensed(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Text(coins.formatted())
                        .font(MMTheme.Typography.mono(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                }
            }

            // Cash
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(MMTheme.Colors.success)
                    .frame(width: 20, height: 14)
                    .overlay(Text("$").font(MMTheme.Typography.mono(10)).foregroundStyle(MMTheme.Colors.onSuccess))
                VStack(alignment: .leading, spacing: 0) {
                    Text("CASH")
                        .font(MMTheme.Typography.condensed(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Text(cash.formatted())
                        .font(MMTheme.Typography.mono(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.successText)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: MMTheme.Layout.hudHeight)
        .background(MMTheme.Colors.gunmetalGradient)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MMTheme.Colors.border).frame(height: 1)
        }
    }
}

// MARK: - Sharp MM16 Player Card

public struct MMPlayerCard: View {
    public let firstName: String
    public let lastName: String
    public let position: String
    public let ovr: Int
    public let tier: MMCardTier
    public var showHighUpgrade: Bool = false

    public init(
        firstName: String,
        lastName: String,
        position: String,
        ovr: Int,
        tier: MMCardTier,
        showHighUpgrade: Bool = false
    ) {
        self.firstName = firstName
        self.lastName = lastName
        self.position = position
        self.ovr = ovr
        self.tier = tier
        self.showHighUpgrade = showHighUpgrade
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            // Card Background
            LinearGradient(
                colors: [MMTheme.Colors.surfaceRaised, MMTheme.Colors.bg],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Subtle radial spotlight
            Circle()
                .fill(tier.color.opacity(0.22))
                .frame(width: 72, height: 72)
                .blur(radius: 10)
                .offset(y: -26)

            // Silhouette placeholder
            Image(systemName: "figure.american.football")
                .font(.system(size: 38))
                .foregroundStyle(MMTheme.Colors.text.opacity(0.85))
                .offset(y: -28)

            // Top-Right OVR + POS
            VStack(alignment: .trailing, spacing: -2) {
                Text("\(ovr)")
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text(position.uppercased())
                    .font(MMTheme.Typography.condensed(10, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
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
        .shadow(color: .black.opacity(0.6), radius: 5, y: 3)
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
