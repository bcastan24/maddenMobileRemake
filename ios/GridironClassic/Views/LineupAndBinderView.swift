import SwiftUI

// MARK: - S07 Manage Lineup & S08 Flippable Player Inspector

public struct LineupView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenBinder: () -> Void
    let onOpenAuctions: () -> Void

    @State private var selectedUnit: LineupUnit = .defense
    @State private var inspectedSlot: LineupSlotKey?

    public init(onOpenBinder: @escaping () -> Void, onOpenAuctions: @escaping () -> Void) {
        self.onOpenBinder = onOpenBinder
        self.onOpenAuctions = onOpenAuctions
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Sub-bar matching S07-manage-lineup.png
            HStack(spacing: 16) {
                ForEach(LineupUnit.allCases, id: \.self) { unit in
                    Button { selectedUnit = unit } label: {
                        HStack(spacing: 5) {
                            Rectangle()
                                .fill(selectedUnit == unit ? MMTheme.Colors.accentText : MMTheme.Colors.textMuted)
                                .frame(width: 6, height: 6)
                            Text(unit.rawValue.uppercased())
                                .font(MMTheme.Typography.condensed(12, weight: .bold))
                                .foregroundStyle(selectedUnit == unit ? MMTheme.Colors.accentText : MMTheme.Colors.textMuted)
                        }
                    }
                }

                // Unit OVRs & Active Boosts
                HStack(spacing: 12) {
                    unitBadge("OFF", store.profile.offenseOvr)
                    unitBadge("DEF", store.profile.defenseOvr)
                    unitBadge("ST", store.profile.specialOvr)
                }
                .padding(.leading, 8)

                if !store.computedOvr.activeBoosts.isEmpty {
                    Text("BOOSTS: " + store.computedOvr.activeBoosts.prefix(3).map { "+\($0.amount) \($0.stat.rawValue)" }.joined(separator: " · "))
                        .font(MMTheme.Typography.mono(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.successText)
                        .lineLimit(1)
                }

                Spacer()

                MMButton("View Items (\(store.playerInstances.filter { $0.status == .bench }.count))", variant: .metallic(underline: MMTheme.Colors.accentText)) {
                    onOpenBinder()
                }
                MMButton("Best Lineup", variant: .metallic(underline: nil)) {
                    store.updateBestLineup()
                }
            }
            .padding(.horizontal, 14)
            .frame(height: MMTheme.Layout.subNavHeight)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            // Formation Grid over Stadium Turf
            ZStack {
                LinearGradient(
                    colors: [MMTheme.Colors.bg, MMTheme.Colors.surface, MMTheme.Colors.turf.opacity(0.85)],
                    startPoint: .top,
                    endPoint: .bottom
                )

                switch selectedUnit {
                case .offense:
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            slotTile(.WR1)
                            slotTile(.OT1)
                            slotTile(.OG1)
                            slotTile(.C)
                            slotTile(.OG2)
                            slotTile(.OT2)
                            slotTile(.TE)
                            slotTile(.WR2)
                        }
                        HStack(spacing: 14) {
                            slotTile(.WR_TE_FLEX, badge: "FLEX")
                            slotTile(.QB, badge: "QB")
                            slotTile(.HB, badge: "HB")
                            slotTile(.FB_FLEX, badge: "HB/FB")
                        }
                    }
                case .defense:
                    VStack(spacing: 10) {
                        HStack(spacing: 8) {
                            slotTile(.CB1)
                            slotTile(.FS)
                            slotTile(.OLB1)
                            slotTile(.MLB1, badge: "3 - 4")
                            slotTile(.MLB_FLEX)
                            slotTile(.OLB2)
                            slotTile(.SS)
                            slotTile(.CB2)
                        }
                        HStack(spacing: 12) {
                            slotTile(.NICKEL, badge: "NICKEL")
                            slotTile(.DE1)
                            slotTile(.DT1, badge: "4 - 3")
                            slotTile(.DT2)
                            slotTile(.DE2)
                            slotTile(.DIME, badge: "DIME")
                        }
                    }
                case .specialTeams:
                    HStack(spacing: 24) {
                        slotTile(.K, badge: "KICKER")
                        slotTile(.P, badge: "PUNTER")
                        slotTile(.KR, badge: "KICK RET")
                        slotTile(.PR, badge: "PUNT RET")
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sheet(item: Binding(
            get: { inspectedSlot.map { SlotBox(slot: $0) } },
            set: { inspectedSlot = $0?.slot }
        )) { box in
            SlotInspectorSheet(slotKey: box.slot, onOpenAuctions: onOpenAuctions)
                .environmentObject(store)
        }
    }

    private func unitBadge(_ label: String, _ val: Int) -> some View {
        HStack(spacing: 3) {
            Text("\(val)")
                .font(MMTheme.Typography.mono(11, weight: .bold))
                .foregroundStyle(MMTheme.Colors.text)
            Text(label)
                .font(MMTheme.Typography.condensed(9, weight: .bold))
                .foregroundStyle(MMTheme.Colors.textMuted)
        }
    }

    private func slotTile(_ key: LineupSlotKey, badge: String? = nil) -> some View {
        VStack(spacing: 2) {
            if let badge {
                Text(badge)
                    .font(MMTheme.Typography.mono(9, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(MMTheme.Colors.bg.opacity(0.9))
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
            }
            Button {
                inspectedSlot = key
            } label: {
                if let inst = store.lineupSlots[key] {
                    let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                    let effOvr = store.computedOvr.effectiveOvrBySlot[key] ?? tpl.baseOvr
                    MMPlayerCard(
                        firstName: tpl.firstName,
                        lastName: tpl.lastName,
                        position: tpl.position.rawValue,
                        ovr: effOvr,
                        tier: tpl.tier
                    )
                } else {
                    VStack {
                        Text(key.displayLabel)
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                    .frame(width: 84, height: 116)
                    .background(MMTheme.Colors.surface.opacity(0.8))
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(style: StrokeStyle(lineWidth: 1, dash: [4])).foregroundStyle(MMTheme.Colors.borderInput))
                }
            }
            .buttonStyle(.plain)
        }
    }
}

private struct SlotBox: Identifiable {
    let slot: LineupSlotKey
    var id: String { slot.rawValue }
}

// MARK: - S08 Player Inspector, Card Flip & Side-by-Side Compare

private struct SlotInspectorSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let slotKey: LineupSlotKey
    let onOpenAuctions: () -> Void

    @State private var showBackStats: Bool = false
    @State private var compareId: UUID?

    var body: some View {
        let slotted = store.lineupSlots[slotKey]
        let slottedTpl = slotted.map { SeedTeamsAndPlayers.template($0.templateId) }
        let candidates = store.playerInstances.filter { inst in
            inst.status == .bench && slotKey.accepts(SeedTeamsAndPlayers.template(inst.templateId).position)
        }

        VStack(spacing: 12) {
            HStack {
                Text("\(slotKey.displayLabel) INSPECTOR")
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                Button("Close") { dismiss() }
                    .font(MMTheme.Typography.condensed(13, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.accentText)
            }

            HStack(alignment: .top, spacing: 16) {
                // Flippable Starter Card
                if let tpl = slottedTpl {
                    VStack(spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) { showBackStats.toggle() }
                        } label: {
                            if showBackStats {
                                cardStatsBack(tpl)
                            } else {
                                MMPlayerCard(firstName: tpl.firstName, lastName: tpl.lastName, position: tpl.position.rawValue, ovr: tpl.baseOvr, tier: tpl.tier)
                            }
                        }
                        .buttonStyle(.plain)
                        Text("\(tpl.era.rawValue) · \(tpl.programName)")
                            .font(MMTheme.Typography.mono(9, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                        Text("Tap card to flip")
                            .font(MMTheme.Typography.mono(9))
                            .foregroundStyle(MMTheme.Colors.accentText)
                    }
                }

                // Bench Candidates + Compare Diff
                VStack(alignment: .leading, spacing: 8) {
                    Text("ELIGIBLE BENCH PLAYERS (\(candidates.count))")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)

                    if candidates.isEmpty {
                        Text("No bench alternatives for \(slotKey.displayLabel). Rip packs or check the Auction House.")
                            .font(MMTheme.Typography.condensed(12, weight: .medium))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                            .padding(.vertical, 20)
                    } else {
                        ScrollView {
                            VStack(spacing: 6) {
                                ForEach(candidates) { cand in
                                    let candTpl = SeedTeamsAndPlayers.template(cand.templateId)
                                    let ovrDelta = candTpl.baseOvr - (slottedTpl?.baseOvr ?? 0)
                                    HStack {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text("\(candTpl.baseOvr) \(candTpl.position.rawValue) \(candTpl.fullName)")
                                                .font(MMTheme.Typography.condensed(13, weight: .bold))
                                                .foregroundStyle(MMTheme.Colors.text)
                                            Text("\(candTpl.programName) · \(candTpl.era.rawValue)")
                                                .font(MMTheme.Typography.mono(9))
                                                .foregroundStyle(MMTheme.Colors.textMuted)
                                        }
                                        Spacer()
                                        Text(ovrDelta >= 0 ? "+\(ovrDelta)" : "\(ovrDelta)")
                                            .font(MMTheme.Typography.mono(11, weight: .bold))
                                            .foregroundStyle(ovrDelta >= 0 ? MMTheme.Colors.successText : MMTheme.Colors.dangerText)
                                        MMButton("Compare", variant: .ghost) { compareId = cand.id }
                                        MMButton("Swap", variant: .success) {
                                            store.swapLineupSlot(slotKey, with: cand.id)
                                            dismiss()
                                        }
                                    }
                                    .padding(8)
                                    .background(MMTheme.Colors.surface)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))
                                }
                            }
                        }
                    }

                    if let cmpId = compareId,
                       let cmpInst = candidates.first(where: { $0.id == cmpId }),
                       let cur = slottedTpl {
                        let cmpTpl = SeedTeamsAndPlayers.template(cmpInst.templateId)
                        HStack(spacing: 12) {
                            ForEach([StatKey.SPD, .STR, .AGI, .AWR, .THP, .CAT, .TAK], id: \.self) { stat in
                                let diff = cmpTpl.stats[stat] - cur.stats[stat]
                                VStack(spacing: 1) {
                                    Text(stat.rawValue).font(MMTheme.Typography.mono(8)).foregroundStyle(MMTheme.Colors.textMuted)
                                    Text("\(diff >= 0 ? "+" : "")\(diff)")
                                        .font(MMTheme.Typography.mono(10, weight: .bold))
                                        .foregroundStyle(diff >= 0 ? MMTheme.Colors.successText : MMTheme.Colors.dangerText)
                                }
                            }
                        }
                        .padding(6)
                        .background(MMTheme.Colors.bg)
                    }
                }
            }
        }
        .padding(16)
        .background(MMTheme.Colors.surfaceRaised)
    }

    private func cardStatsBack(_ tpl: PlayerTemplate) -> some View {
        VStack(spacing: 4) {
            Text(tpl.lastName.uppercased())
                .font(MMTheme.Typography.condensed(11, weight: .bold))
                .foregroundStyle(MMTheme.Colors.text)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 3), spacing: 3) {
                ForEach([StatKey.SPD, .STR, .AGI, .ACC, .AWR, .CAT, .THP, .TRK, .TAK], id: \.self) { k in
                    VStack(spacing: 0) {
                        Text(k.rawValue).font(MMTheme.Typography.mono(7)).foregroundStyle(MMTheme.Colors.textMuted)
                        Text("\(tpl.stats[k])").font(MMTheme.Typography.mono(9, weight: .bold)).foregroundStyle(MMTheme.Colors.text)
                    }
                    .padding(2)
                    .background(MMTheme.Colors.surfaceRaised)
                }
            }
        }
        .padding(6)
        .frame(width: 84, height: 116)
        .background(MMTheme.Colors.surface)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(tpl.tier.color, lineWidth: 1.2))
    }
}

// MARK: - S09 Item Binder (My Items)

public struct BinderView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenSets: () -> Void
    let onOpenAuctions: () -> Void

    @State private var searchText: String = ""
    @State private var filterTier: MMCardTier?
    @State private var selectedPlayerIds: Set<UUID> = []
    @State private var postAuctionTarget: PlayerInstance?

    public init(onOpenSets: @escaping () -> Void, onOpenAuctions: @escaping () -> Void) {
        self.onOpenSets = onOpenSets
        self.onOpenAuctions = onOpenAuctions
    }

    public var body: some View {
        let benchPlayers = store.playerInstances.filter { inst in
            guard inst.status == .bench else { return false }
            let tpl = SeedTeamsAndPlayers.template(inst.templateId)
            if let tier = filterTier, tpl.tier != tier { return false }
            if !searchText.isEmpty && !tpl.fullName.localizedCaseInsensitiveContains(searchText) { return false }
            return true
        }

        VStack(spacing: 0) {
            HStack(spacing: 10) {
                TextField("Filter players...", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 180)

                ForEach(MMCardTier.allCases, id: \.self) { tier in
                    Button {
                        filterTier = (filterTier == tier) ? nil : tier
                    } label: {
                        Text(tier.rawValue.uppercased())
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(filterTier == tier ? tier.color : MMTheme.Colors.surfaceRaised)
                            .foregroundStyle(filterTier == tier ? MMTheme.Colors.bg : MMTheme.Colors.textMuted)
                    }
                }

                Spacer()

                if !selectedPlayerIds.isEmpty {
                    MMButton("Quicksell (\(selectedPlayerIds.count))", variant: .danger) {
                        _ = store.quicksell(playerIds: Array(selectedPlayerIds), collectibleIds: [])
                        selectedPlayerIds.removeAll()
                    }
                }
                MMButton("Sets", variant: .metallic(underline: MMTheme.Colors.accentText), action: onOpenSets)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(MMTheme.Colors.surface)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("COLLECTIBLES & TROPHIES")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(SeedCatalogs.collectibles) { col in
                                let qty = store.collectibles[col.id] ?? 0
                                if qty > 0 {
                                    VStack(spacing: 4) {
                                        Text("x\(qty)")
                                            .font(MMTheme.Typography.mono(11, weight: .bold))
                                            .foregroundStyle(MMTheme.Colors.warningText)
                                        Text(col.title)
                                            .font(MMTheme.Typography.condensed(11, weight: .bold))
                                            .foregroundStyle(MMTheme.Colors.text)
                                            .multilineTextAlignment(.center)
                                        if col.quicksellCoins > 0 {
                                            MMButton("QS \(col.quicksellCoins)", variant: .ghost) {
                                                _ = store.quicksell(playerIds: [], collectibleIds: [col.id])
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .frame(width: 110, height: 90)
                                    .background(MMTheme.Colors.surfaceRaised)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(col.tier.color, lineWidth: 1))
                                }
                            }
                        }
                    }

                    Text("BENCH PLAYERS (\(benchPlayers.count))")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 7), spacing: 10) {
                        ForEach(benchPlayers) { inst in
                            let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                            let isSelected = selectedPlayerIds.contains(inst.id)
                            VStack(spacing: 4) {
                                Button {
                                    if isSelected { selectedPlayerIds.remove(inst.id) }
                                    else { selectedPlayerIds.insert(inst.id) }
                                } label: {
                                    MMPlayerCard(firstName: tpl.firstName, lastName: tpl.lastName, position: tpl.position.rawValue, ovr: tpl.baseOvr, tier: tpl.tier)
                                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(isSelected ? MMTheme.Colors.dangerText : Color.clear, lineWidth: 2))
                                }
                                .buttonStyle(.plain)

                                if tpl.isAuctionable {
                                    Button("Sell AH") { postAuctionTarget = inst }
                                        .font(MMTheme.Typography.mono(9, weight: .bold))
                                        .foregroundStyle(MMTheme.Colors.accentText)
                                }
                            }
                        }
                    }
                }
                .padding(14)
            }
        }
        .sheet(item: $postAuctionTarget) { inst in
            PostAuctionSheet(playerInstance: inst) {
                postAuctionTarget = nil
                onOpenAuctions()
            }
            .environmentObject(store)
        }
    }
}
