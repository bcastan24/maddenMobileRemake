import SwiftUI

/// Xcode Preview gallery verifying MM16 landscape tokens & primitives in isolation.
public struct DesignSystemPreview: View {
    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            MMTopResourceHUD(
                title: "Manage Lineup",
                showBack: true,
                staminaCur: 33,
                staminaMax: 33,
                coins: 176_485,
                cash: 450,
                onNavTap: {}
            )

            HStack(spacing: 16) {
                MMPlayerCard(firstName: "Tom", lastName: "Brady", position: "QB", ovr: 90, tier: .elite)
                MMPlayerCard(firstName: "Chris", lastName: "Ivory", position: "HB", ovr: 83, tier: .gold, showHighUpgrade: true)
                MMPlayerCard(firstName: "T.", lastName: "Brooks", position: "CB", ovr: 73, tier: .silver)
                MMPlayerCard(firstName: "J.", lastName: "Cole", position: "K", ovr: 64, tier: .bronze)

                Spacer()

                VStack(alignment: .trailing, spacing: 10) {
                    MMButton("View Items", variant: .metallic(underline: MMTheme.Colors.accentText), action: {})
                    MMButton("Best Lineup", variant: .metallic(underline: nil), action: {})
                    MMButton("Update Team", variant: .metallic(underline: MMTheme.Colors.successText), action: {})
                }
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
