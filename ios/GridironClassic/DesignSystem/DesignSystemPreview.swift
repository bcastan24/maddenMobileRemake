import SwiftUI

/// Xcode Preview gallery verifying MM16 landscape tokens, portraits & primitives in isolation.
public struct DesignSystemPreview: View {
    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            MMTopResourceHUD(
                title: "Manage Lineup",
                showBack: true,
                modeColor: MMTheme.Colors.accentText,
                staminaCur: 24,
                staminaMax: 32,
                staminaTimer: "02:03",
                coins: 176_485,
                cash: 450,
                onNavTap: {}
            )

            HStack(spacing: 16) {
                MMPlayerCard(firstName: "Odell", lastName: "Beckham Jr.", position: "WR", ovr: 99, tier: .master, teamAbbr: "NYG", jerseyNumber: 13, programName: "Mobile Master", primaryHex: 0x0B2265, secondaryHex: 0xA71930)
                MMPlayerCard(firstName: "Tom", lastName: "Brady", position: "QB", ovr: 90, tier: .elite, teamAbbr: "NE", jerseyNumber: 12, programName: "Base Elite", primaryHex: 0x002244, secondaryHex: 0xC60C30)
                MMPlayerCard(firstName: "Chris", lastName: "Ivory", position: "HB", ovr: 83, tier: .gold, teamAbbr: "NYJ", jerseyNumber: 33, programName: "TOTW", primaryHex: 0x125740, secondaryHex: 0xFFFFFF, showHighUpgrade: true)
                MMPlayerCard(firstName: "T.", lastName: "Brooks", position: "CB", ovr: 73, tier: .silver, teamAbbr: "DEN", jerseyNumber: 24, primaryHex: 0xFB4F14, secondaryHex: 0x002244)

                Spacer()

                MMFanKickMeter(aimAngleDegrees: -12, powerFill: 0.85)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [MMTheme.Colors.bg, MMTheme.Colors.turf.opacity(0.65)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .background(MMTheme.Colors.bg)
    }
}

#Preview("MM16 Landscape Design System", traits: .landscapeLeft) {
    DesignSystemPreview()
}
