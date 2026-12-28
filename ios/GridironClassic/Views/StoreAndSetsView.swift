import SwiftUI

// MARK: - S11 Store

public struct StoreView: View {
    @EnvironmentObject private var store: GameStore
    @State private var selectedCategory = "Featured"
    @State private var infoPack: PackDefinition?

    private let tabs = ["Featured", "Player Packs", "Bundles", "Refills"]

    public init() {}

    private var filteredPacks: [PackDefinition] {
        SeedCatalogs.packs.filter { pack in
            guard pack.id != "pack_starter" else { return false }
            if selectedCategory == "Featured" { return true }
            return pack.category == selectedCategory
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                ForEach(tabs, id: \.self) { t in
                    MMButton(t, variant: selectedCategory == t ? .primary : .metallic(underline: nil)) {
                        selectedCategory = t
                    }
                }
                Spacer()
                MMButton("SEND A GIFT", variant: .lightFramed(underline: MMTheme.Colors.accent)) {
                    store.showToast("Gift Dispatched", "Sent a Pro Pack Voucher greeting to your League mates!")
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            if selectedCategory == "Refills" {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("STAMINA REFILL")
                            .font(MMTheme.Typography.condensed(18, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                        Text("Instantly replenish \(store.profile.staminaMax) Stamina for Live Events & Head-to-Head.")
                            .font(MMTheme.Typography.condensed(12, weight: .medium))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                        MMButton("REFILL FULL — 100 CASH", variant: .success, isDisabled: store.profile.maddenCash < 100) {
                            _ = store.refillStaminaWithCash()
                        }
                    }
                    .padding(18)
                    .frame(width: 340)
                    .background(MMTheme.Colors.surfaceRaised)
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                    Spacer()
                }
                .padding(18)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(filteredPacks) { pack in
                            packTile(pack)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .sheet(item: $infoPack) { pack in
            VStack(spacing: 12) {
                Text(pack.title.uppercased())
                    .font(MMTheme.Typography.condensed(20, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text(pack.subtitle)
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .multilineTextAlignment(.center)
                Text("Guaranteed Elites: \(pack.guaranteedElite ? "YES (1+)" : "Chance") · Gold+: \(pack.guaranteedGoldCount) · Trophies: \(pack.trophyCount)")
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.warningText)
                MMButton("CLOSE", variant: .metallic(underline: nil)) { infoPack = nil }
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MMTheme.Colors.surface)
        }
    }

    private func packTile(_ pack: PackDefinition) -> some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 8) {
                // Header + [i] info button
                HStack {
                    Spacer()
                    Button { infoPack = pack } label: {
                        Text("i")
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                            .frame(width: 20, height: 20)
                            .background(MMTheme.Colors.bg)
                            .overlay(Circle().stroke(MMTheme.Colors.border, lineWidth: 1))
                            .clipShape(Circle())
                    }
                }

                // Visual Foil Pack Artwork with Sample Card Silhouette
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [packAccentColor(pack), MMTheme.Colors.bg],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 118)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(packAccentColor(pack), lineWidth: 1.5))

                    HStack(spacing: -18) {
                        MMTeamCrest(abbr: "NFL", primaryHex: 0x1E293B, secondaryHex: 0xEAB308, size: 42)
                            .rotationEffect(.degrees(-8))
                        MMTeamHelmet(abbr: "99", primaryHex: 0xDC2626, secondaryHex: 0xF8FAFC, size: 54)
                    }

                    VStack {
                        Spacer()
                        Text(pack.title.uppercased())
                            .font(MMTheme.Typography.condensed(14, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.black.opacity(0.75))
                    }
                    .padding(.bottom, 6)
                }

                Text(pack.subtitle)
                    .font(MMTheme.Typography.condensed(10.5, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .lineLimit(2)
                    .frame(height: 28, alignment: .top)

                Spacer(minLength: 2)

                // Dual Coin & Cash Purchase Buttons with gold/green bottom underline
                HStack(spacing: 6) {
                    if let coins = pack.costCoins {
                        let canAfford = store.profile.coins >= coins
                        MMButton("\(coins.formatted()) COINS", variant: .metallic(underline: canAfford ? MMTheme.Colors.warning : MMTheme.Colors.danger), isDisabled: !canAfford) {
                            if let items = store.openPack(pack.id, useCash: false) {
                                store.pendingPackReveal = (pack.title, items)
                            }
                        }
                    }
                    if let cash = pack.costCash {
                        let canAfford = store.profile.maddenCash >= cash
                        MMButton("\(cash) CASH", variant: .metallic(underline: canAfford ? MMTheme.Colors.success : MMTheme.Colors.danger), isDisabled: !canAfford) {
                            if let items = store.openPack(pack.id, useCash: true) {
                                store.pendingPackReveal = (pack.title, items)
                            }
                        }
                    }
                }
            }
            .padding(10)
            .frame(width: 248, height: 248)
            .background(MMTheme.Colors.surfaceRaised)
            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))

            // Corner Sash Badge (NEW / #1 ITEM)
            if let ribbon = pack.ribbonTag {
                Text(ribbon)
                    .font(MMTheme.Typography.condensed(9.5, weight: .heavy))
                    .foregroundStyle(ribbon == "#1 ITEM" ? MMTheme.Colors.onWarning : MMTheme.Colors.onDanger)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 3)
                    .background(ribbon == "#1 ITEM" ? MMTheme.Colors.warning : MMTheme.Colors.danger)
                    .offset(x: 8, y: 8)
            }
        }
    }

    private func packAccentColor(_ pack: PackDefinition) -> Color {
        if pack.id.contains("freeze") { return MMTheme.Colors.accentText }
        if pack.id.contains("legends") { return MMTheme.Colors.tierMaster }
        if pack.guaranteedElite { return MMTheme.Colors.danger }
        return MMTheme.Colors.warning
    }
}

// MARK: - S12 Pack Opening Overlay (Tap-to-Rip + HIGH Upgrade Badges)

public struct PackOpeningOverlayView: View {
    @EnvironmentObject private var store: GameStore
    let packTitle: String
    let items: [PackRevealItem]
    let onUpdateTeam: () -> Void
    let onGoToSets: () -> Void
    let onContinue: () -> Void

    @State private var revealedIndices: Set<Int> = []

    public init(
        packTitle: String,
        items: [PackRevealItem],
        onUpdateTeam: @escaping () -> Void,
        onGoToSets: @escaping () -> Void,
        onContinue: @escaping () -> Void
    ) {
        self.packTitle = packTitle
        self.items = items
        self.onUpdateTeam = onUpdateTeam
        self.onGoToSets = onGoToSets
        self.onContinue = onContinue
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.90).ignoresSafeArea()
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(packTitle.uppercased())
                            .font(MMTheme.Typography.condensed(22, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.warningText)
                        Text("Tap each card to reveal, or flip all at once.")
                            .font(MMTheme.Typography.condensed(11, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                    Spacer()
                    MMButton("REVEAL ALL", variant: .primary) {
                        withAnimation(Animation.easeOut(duration: 0.28)) {
                            revealedIndices = Set(items.indices)
                        }
                    }
                }
                .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                            let isRevealed = revealedIndices.contains(idx)
                            Group {
                                if isRevealed {
                                    revealedCardView(item)
                                } else {
                                    unrevealedCardBack(idx: idx)
                                }
                            }
                            .onTapGesture {
                                withAnimation(Animation.easeOut(duration: 0.28)) {
                                    _ = revealedIndices.insert(idx)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }

                HStack(spacing: 12) {
                    MMButton("GO TO SETS", variant: .metallic(underline: nil)) {
                        revealedIndices = Set(items.indices)
                        onGoToSets()
                    }
                    MMButton("UPDATE TEAM", variant: .success) {
                        onUpdateTeam()
                    }
                    MMButton("CONTINUE", variant: .primary) {
                        onContinue()
                    }
                }
            }
            .padding(.vertical, 16)
        }
    }

    private func unrevealedCardBack(idx: Int) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3)
                .fill(
                    LinearGradient(
                        colors: [MMTheme.Colors.surfaceRaised, MMTheme.Colors.accent.opacity(0.6), MMTheme.Colors.bg],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 96, height: 132)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(MMTheme.Colors.warningText, lineWidth: 1.5))

            VStack(spacing: 6) {
                Image(systemName: "football.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(MMTheme.Colors.warningText)
                Text("TAP CARD #\(idx + 1)")
                    .font(MMTheme.Typography.condensed(10, weight: .heavy))
                    .foregroundStyle(.white)
            }
        }
        .shadow(color: MMTheme.Colors.warningText.opacity(0.35), radius: 8)
    }

    @ViewBuilder
    private func revealedCardView(_ item: PackRevealItem) -> some View {
        switch item {
        case .player(let inst):
            let tpl = SeedTeamsAndPlayers.template(inst.templateId)
            MMPlayerCard(template: tpl, showHighUpgrade: store.isUpgradeOverLineup(tpl))
                .scaleEffect(1.12)
                .frame(width: 96, height: 132)
        case .collectible(let tid, let qty):
            let col = SeedCatalogs.collectible(tid)
            VStack(spacing: 6) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(col.tier.color)
                Text(col.title.uppercased())
                    .font(MMTheme.Typography.condensed(10, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                    .multilineTextAlignment(.center)
                Text("x\(qty)")
                    .font(MMTheme.Typography.mono(10, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.successText)
            }
            .padding(8)
            .frame(width: 96, height: 132)
            .background(MMTheme.Colors.surfaceRaised)
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(col.tier.color, lineWidth: 1.5))
        }
    }
}

// MARK: - S10 / S10b Sets Hub & 2x5 Drag/Tap Set Detail Tray

public struct SetsHubView: View {
    @EnvironmentObject private var store: GameStore
    @State private var selectedCategory: SetCategory = .recommended
    @State private var activeSetIndex: Int?

    public init() {}

    private var filteredSets: [SetDefinition] {
        SeedCatalogs.sets.filter { $0.category == selectedCategory }
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(SetCategory.allCases, id: \.self) { cat in
                    MMButton(cat.rawValue, variant: selectedCategory == cat ? .primary : .metallic(underline: nil)) {
                        selectedCategory = cat
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                    ForEach(Array(filteredSets.enumerated()), id: \.element.id) { idx, set in
                        let prog = store.setProgress[set.id] ?? SetProgressState()
                        let filled = prog.slottedPlayerIds.count + prog.slottedCollectibles.count
                        let total = set.requirements.count

                        Button {
                            activeSetIndex = idx
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    if set.isRepeatable {
                                        Text("↻ REPEATABLE")
                                            .font(MMTheme.Typography.mono(8.5, weight: .bold))
                                            .foregroundStyle(MMTheme.Colors.accentText)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(MMTheme.Colors.bg)
                                    }
                                    Spacer()
                                    Text("DONE: \(prog.completionsCount)")
                                        .font(MMTheme.Typography.mono(9, weight: .bold))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                }

                                Text(set.title.uppercased())
                                    .font(MMTheme.Typography.condensed(14, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)

                                Text(set.description)
                                    .font(MMTheme.Typography.condensed(10.5, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                                    .lineLimit(2)

                                Spacer(minLength: 2)

                                // Progress Bar
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text("PROGRESS")
                                            .font(MMTheme.Typography.condensed(9, weight: .bold))
                                            .foregroundStyle(MMTheme.Colors.textMuted)
                                        Spacer()
                                        Text("\(filled) / \(total)")
                                            .font(MMTheme.Typography.mono(10, weight: .bold))
                                            .foregroundStyle(filled == total ? MMTheme.Colors.successText : MMTheme.Colors.warningText)
                                    }
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Rectangle().fill(MMTheme.Colors.bg)
                                            Rectangle()
                                                .fill(filled == total ? MMTheme.Colors.successText : MMTheme.Colors.warning)
                                                .frame(width: geo.size.width * CGFloat(filled) / CGFloat(max(1, total)))
                                        }
                                    }
                                    .frame(height: 5)
                                }
                            }
                            .padding(12)
                            .frame(height: 138)
                            .background(MMTheme.Colors.surfaceRaised)
                            .overlay(Rectangle().stroke(filled == total ? MMTheme.Colors.successText : MMTheme.Colors.border, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
        }
        .overlay {
            if let idx = activeSetIndex, idx < filteredSets.count {
                SetDetailModal(
                    sets: filteredSets,
                    currentIndex: $activeSetIndex
                )
                .environmentObject(store)
            }
        }
    }
}

// MARK: - S10b Set Detail Modal (2x5 Grid + Opposing Arrows + Bench Tray)

private struct SetDetailModal: View {
    @EnvironmentObject private var store: GameStore
    let sets: [SetDefinition]
    @Binding var currentIndex: Int?

    private var set: SetDefinition {
        sets[min(max(0, currentIndex ?? 0), sets.count - 1)]
    }

    private var prog: SetProgressState {
        store.setProgress[set.id] ?? SetProgressState()
    }

    private var filledCount: Int {
        prog.slottedPlayerIds.count + prog.slottedCollectibles.count
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.84).ignoresSafeArea()
            VStack(spacing: 10) {
                // Header: PREVIOUS | Title | CLAIM | NEXT | X
                HStack(spacing: 8) {
                    MMButton("PREVIOUS", variant: .metallic(underline: nil), isDisabled: (currentIndex ?? 0) == 0) {
                        if let i = currentIndex, i > 0 { currentIndex = i - 1 }
                    }

                    Spacer()

                    VStack(spacing: 1) {
                        Text(set.title.uppercased())
                            .font(MMTheme.Typography.condensed(17, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                        Text("\(filledCount) / \(set.requirements.count) ITEMS SLOTTED")
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .foregroundStyle(filledCount == set.requirements.count ? MMTheme.Colors.successText : MMTheme.Colors.warningText)
                    }

                    Spacer()

                    MMButton("AUTO ADD", variant: .primary) {
                        store.autoAddSet(set.id)
                    }
                    MMButton("CLAIM", variant: .success, isDisabled: filledCount < set.requirements.count) {
                        if let rewards = store.claimSet(set.id) {
                            store.pendingPackReveal = (set.title, rewards)
                        }
                    }
                    MMButton("NEXT", variant: .metallic(underline: nil), isDisabled: (currentIndex ?? 0) >= sets.count - 1) {
                        if let i = currentIndex, i < sets.count - 1 { currentIndex = i + 1 }
                    }
                    MMButton("×", variant: .danger) { currentIndex = nil }
                }

                // Middle: 2x5 Slot Grid + Opposing Arrows + Reward Card
                HStack(spacing: 16) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                        ForEach(set.requirements, id: \.slotIndex) { req in
                            let pid = prog.slottedPlayerIds[req.slotIndex]
                            let cid = prog.slottedCollectibles[req.slotIndex]
                            let isFilled = pid != nil || cid != nil

                            Button {
                                if isFilled {
                                    store.unslotSet(set.id, slotIndex: req.slotIndex)
                                } else {
                                    store.slotEligibleItem(set.id, req: req)
                                }
                            } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: isFilled ? "checkmark.seal.fill" : "plus.rectangle.on.rectangle")
                                        .font(.system(size: 16))
                                        .foregroundStyle(isFilled ? MMTheme.Colors.successText : MMTheme.Colors.textMuted)
                                    Text(req.label.uppercased())
                                        .font(MMTheme.Typography.condensed(9, weight: .bold))
                                        .foregroundStyle(MMTheme.Colors.text)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background(isFilled ? MMTheme.Colors.turf : MMTheme.Colors.bg)
                                .overlay(Rectangle().stroke(isFilled ? MMTheme.Colors.successText : (req.requiredTier?.color ?? MMTheme.Colors.border), lineWidth: 1.5))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.warningText)
                        Text("REWARD")
                            .font(MMTheme.Typography.condensed(9, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }

                    // Reward Card Preview
                    rewardPreviewBox
                }
                .padding(10)
                .background(MMTheme.Colors.surfaceRaised)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

                // Bottom: Eligible Bench Tray (Tap to slot)
                eligibleBenchTray
            }
            .padding(14)
            .frame(maxWidth: 790, maxHeight: 356)
            .background(MMTheme.Colors.surface)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
        }
    }

    @ViewBuilder
    private var rewardPreviewBox: some View {
        if let tplId = set.rewardPlayerTemplateId {
            MMPlayerCard(template: SeedTeamsAndPlayers.template(tplId))
        } else {
            VStack(spacing: 6) {
                Image(systemName: "gift.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(MMTheme.Colors.warningText)
                Text(set.rewardPackId != nil ? SeedCatalogs.pack(set.rewardPackId!).title.uppercased() : "UPGRADE REWARD")
                    .font(MMTheme.Typography.condensed(11, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                    .multilineTextAlignment(.center)
                if set.rewardCoins > 0 {
                    Text("+\(set.rewardCoins.formatted()) COINS")
                        .font(MMTheme.Typography.mono(9.5, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.warningText)
                }
            }
            .padding(8)
            .frame(width: 96, height: 116)
            .background(MMTheme.Colors.bg)
            .overlay(Rectangle().stroke(MMTheme.Colors.warningText, lineWidth: 1.5))
        }
    }

    private var eligibleBenchTray: some View {
        let openReqs = set.requirements.filter { prog.slottedPlayerIds[$0.slotIndex] == nil && prog.slottedCollectibles[$0.slotIndex] == nil }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Text("ELIGIBLE BENCH:")
                    .font(MMTheme.Typography.condensed(10, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                if openReqs.isEmpty {
                    Text("All slots full — press CLAIM above!")
                        .font(MMTheme.Typography.condensed(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.successText)
                } else {
                    ForEach(openReqs.prefix(5), id: \.slotIndex) { req in
                        Button {
                            store.slotEligibleItem(set.id, req: req)
                        } label: {
                            HStack(spacing: 6) {
                                Text("+ \(req.label.uppercased())")
                                    .font(MMTheme.Typography.condensed(10, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.text)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(MMTheme.Colors.bg)
                            .overlay(Rectangle().stroke(req.requiredTier?.color ?? MMTheme.Colors.border, lineWidth: 1))
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 36)
        .background(MMTheme.Colors.bg.opacity(0.65))
        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
    }
}
