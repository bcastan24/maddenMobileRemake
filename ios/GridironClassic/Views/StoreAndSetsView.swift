import SwiftUI

// MARK: - S11 Store & Packs

public struct StoreView: View {
    @EnvironmentObject private var store: GameStore
    @State private var selectedTab: String = "Featured"
    private let tabs = ["Featured", "Packs", "Bundles", "Refills"]

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                ForEach(tabs, id: \.self) { t in
                    Button { selectedTab = t } label: {
                        Text(t.uppercased())
                            .font(MMTheme.Typography.condensed(13, weight: .bold))
                            .foregroundStyle(selectedTab == t ? MMTheme.Colors.accentText : MMTheme.Colors.textMuted)
                    }
                }
                Spacer()
                Text("CURRENT · 2015–16 · LEGENDS · THEMED PROMOS")
                    .font(MMTheme.Typography.mono(9, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.warningText)
            }
            .padding(.horizontal, 16)
            .frame(height: MMTheme.Layout.subNavHeight)
            .background(MMTheme.Colors.surface)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    if selectedTab == "Refills" {
                        VStack(spacing: 12) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(MMTheme.Colors.warningText)
                            Text("FULL STAMINA REFILL")
                                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("Restore \(store.profile.staminaMax)/\(store.profile.staminaMax) Stamina immediately.")
                                .font(MMTheme.Typography.condensed(12))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                            MMButton("99 Cash", variant: .success, isDisabled: store.profile.maddenCash < 99) {
                                _ = store.refillStaminaWithCash()
                            }
                        }
                        .padding(18)
                        .frame(width: 240, height: 240)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(MMTheme.Colors.warning, lineWidth: 1.5))
                    } else {
                        ForEach(SeedCatalogs.packs.filter { $0.id != "pack_starter" && ($0.category == selectedTab || selectedTab == "Featured") }) { pack in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(pack.title.uppercased())
                                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text(pack.subtitle)
                                    .font(MMTheme.Typography.condensed(12, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                HStack(spacing: 8) {
                                    if let coins = pack.costCoins {
                                        MMButton("\(coins.formatted()) Coins", variant: .primary, isDisabled: store.profile.coins < coins) {
                                            if let items = store.openPack(pack.id, useCash: false) {
                                                store.pendingPackReveal = (pack.title, items)
                                            }
                                        }
                                    }
                                    if let cash = pack.costCash {
                                        MMButton("\(cash) Cash", variant: .success, isDisabled: store.profile.maddenCash < cash) {
                                            if let items = store.openPack(pack.id, useCash: true) {
                                                store.pendingPackReveal = (pack.title, items)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .frame(width: 250, height: 230)
                            .background(MMTheme.Colors.surfaceRaised)
                            .overlay(RoundedRectangle(cornerRadius: 3).stroke(pack.guaranteedElite ? MMTheme.Colors.tierElite : MMTheme.Colors.border, lineWidth: 1.5))
                        }
                    }
                }
                .padding(18)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MMTheme.Colors.bg)
        }
    }
}

// MARK: - S12 Pack Opening Sequence (Foil Tear + Reveal All + HIGH Upgrade Badges)

public struct PackOpeningOverlayView: View {
    @EnvironmentObject private var store: GameStore
    let packTitle: String
    let items: [PackRevealItem]
    let onUpdateTeam: () -> Void
    let onGoToSets: () -> Void
    let onContinue: () -> Void

    @State private var packOpened: Bool = false
    @State private var revealedIndices: Set<Int> = []

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(packTitle.uppercased())
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                Text("\(store.profile.teamOvr) OVR")
                    .font(MMTheme.Typography.mono(12, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.accentText)
            }
            .padding(.horizontal, 18)
            .frame(height: 46)
            .background(MMTheme.Colors.gunmetalGradient)

            if !packOpened {
                VStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(colors: [MMTheme.Colors.accent, MMTheme.Colors.surfaceRaised], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 170, height: 220)
                        .overlay(
                            VStack(spacing: 8) {
                                Image(systemName: "football.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(MMTheme.Colors.warningText)
                                Text(packTitle.uppercased())
                                    .font(MMTheme.Typography.condensed(16, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)
                                    .multilineTextAlignment(.center)
                                Text("TAP TO RIP OPEN")
                                    .font(MMTheme.Typography.mono(10, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.accentText)
                            }
                            .padding(12)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(MMTheme.Colors.warning, lineWidth: 2))
                        .onTapGesture {
                            withAnimation(.spring()) { packOpened = true }
                        }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Text("Tap each item to reveal/view details. Swipe to scroll.")
                    .font(MMTheme.Typography.condensed(12, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .background(MMTheme.Colors.surface)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                            let isRevealed = revealedIndices.contains(idx)
                            Button {
                                withAnimation(.easeInOut(duration: 0.22)) {
                                    _ = revealedIndices.insert(idx)
                                }
                            } label: {
                                if !isRevealed {
                                    VStack(spacing: 6) {
                                        Image(systemName: "shield.fill")
                                            .font(.system(size: 28))
                                            .foregroundStyle(MMTheme.Colors.accentText)
                                        Text("TAP TO REVEAL")
                                            .font(MMTheme.Typography.mono(9, weight: .bold))
                                            .foregroundStyle(MMTheme.Colors.textMuted)
                                    }
                                    .frame(width: 100, height: 138)
                                    .background(MMTheme.Colors.surfaceRaised)
                                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(MMTheme.Colors.border, lineWidth: 1.5))
                                } else {
                                    switch item {
                                    case .player(let inst):
                                        let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                                        let isHigh = store.isUpgradeOverLineup(tpl)
                                        MMPlayerCard(
                                            firstName: tpl.firstName,
                                            lastName: tpl.lastName,
                                            position: tpl.position.rawValue,
                                            ovr: tpl.baseOvr,
                                            tier: tpl.tier,
                                            showHighUpgrade: isHigh
                                        )
                                        .scaleEffect(1.12)
                                        .padding(.horizontal, 6)
                                    case .collectible(let tid, _):
                                        let col = SeedCatalogs.collectible(tid)
                                        VStack(spacing: 6) {
                                            Image(systemName: "trophy.fill")
                                                .font(.system(size: 26))
                                                .foregroundStyle(col.tier.color)
                                            Text("COLLECTIBLE")
                                                .font(MMTheme.Typography.mono(8, weight: .bold))
                                                .foregroundStyle(MMTheme.Colors.textMuted)
                                            Text(col.title.uppercased())
                                                .font(MMTheme.Typography.condensed(11, weight: .bold))
                                                .foregroundStyle(MMTheme.Colors.text)
                                                .multilineTextAlignment(.center)
                                        }
                                        .padding(8)
                                        .frame(width: 100, height: 138)
                                        .background(MMTheme.Colors.surfaceRaised)
                                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(col.tier.color, lineWidth: 1.5))
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Footer matching S12-pack-opening.png
                HStack {
                    MMButton("Go To Sets", variant: .metallic(underline: nil), action: onGoToSets)
                    if revealedIndices.count < items.count {
                        MMButton("Reveal All", variant: .primary) {
                            revealedIndices = Set(items.indices)
                        }
                    }
                    Spacer()
                    MMButton("Update Team", variant: .metallic(underline: MMTheme.Colors.successText), action: onUpdateTeam)
                    MMButton("Continue", variant: .metallic(underline: nil), action: onContinue)
                }
                .padding(.horizontal, 20)
                .frame(height: 50)
                .background(MMTheme.Colors.surface)
            }
        }
        .background(MMTheme.Colors.bg.ignoresSafeArea())
    }
}

// MARK: - S10 Sets Hub

public struct SetsHubView: View {
    @EnvironmentObject private var store: GameStore
    @State private var selectedCategory: SetCategory = .upgrades

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(SetCategory.allCases, id: \.self) { cat in
                        Button { selectedCategory = cat } label: {
                            Text(cat.rawValue.uppercased())
                                .font(MMTheme.Typography.condensed(12, weight: .bold))
                                .foregroundStyle(selectedCategory == cat ? MMTheme.Colors.accentText : MMTheme.Colors.textMuted)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .frame(height: MMTheme.Layout.subNavHeight)
            .background(MMTheme.Colors.surface)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(SeedCatalogs.sets.filter { $0.category == selectedCategory }) { setDef in
                        let prog = store.setProgress[setDef.id] ?? SetProgressState()
                        let filled = prog.slottedPlayerIds.count + prog.slottedCollectibles.count
                        let isCompleteAndLocked = !setDef.isRepeatable && prog.completionsCount > 0

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(setDef.title.uppercased())
                                        .font(MMTheme.Typography.condensed(16, weight: .heavy))
                                        .foregroundStyle(MMTheme.Colors.text)
                                    Text(setDef.description)
                                        .font(MMTheme.Typography.condensed(12))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                }
                                Spacer()
                                Text("\(filled)/\(setDef.requirements.count)")
                                    .font(MMTheme.Typography.mono(13, weight: .bold))
                                    .foregroundStyle(filled == setDef.requirements.count ? MMTheme.Colors.successText : MMTheme.Colors.warningText)
                            }

                            HStack(spacing: 8) {
                                ForEach(setDef.requirements, id: \.slotIndex) { req in
                                    let isFilled = prog.slottedPlayerIds[req.slotIndex] != nil || prog.slottedCollectibles[req.slotIndex] != nil
                                    Button {
                                        if isFilled { store.unslotSet(setDef.id, slotIndex: req.slotIndex) }
                                    } label: {
                                        VStack(spacing: 4) {
                                            Image(systemName: isFilled ? "checkmark.circle.fill" : "plus.circle")
                                                .foregroundStyle(isFilled ? MMTheme.Colors.successText : MMTheme.Colors.textMuted)
                                            Text(req.label)
                                                .font(MMTheme.Typography.condensed(10, weight: .bold))
                                                .foregroundStyle(MMTheme.Colors.text)
                                                .multilineTextAlignment(.center)
                                        }
                                        .padding(6)
                                        .frame(width: 82, height: 68)
                                        .background(MMTheme.Colors.surface)
                                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(isFilled ? MMTheme.Colors.successText : MMTheme.Colors.borderInput, style: isFilled ? StrokeStyle(lineWidth: 1.5) : StrokeStyle(lineWidth: 1, dash: [4])))
                                    }
                                    .disabled(!isFilled || isCompleteAndLocked)
                                }

                                Spacer()

                                if isCompleteAndLocked {
                                    Text("COMPLETED")
                                        .font(MMTheme.Typography.mono(11, weight: .bold))
                                        .foregroundStyle(MMTheme.Colors.successText)
                                } else {
                                    VStack(spacing: 6) {
                                        MMButton("Auto Add", variant: .primary) {
                                            store.autoAddSet(setDef.id)
                                        }
                                        MMButton("Claim", variant: .success, isDisabled: filled < setDef.requirements.count) {
                                            if let items = store.claimSet(setDef.id) {
                                                store.pendingPackReveal = (setDef.title, items)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding(12)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                }
                .padding(16)
            }
            .background(MMTheme.Colors.bg)
        }
    }
}
