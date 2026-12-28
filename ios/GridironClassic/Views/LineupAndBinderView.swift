import SwiftUI

// MARK: - S07 / S07b / S07c Manage Lineup (Offense, Defense, Special)

public struct LineupView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenBinder: () -> Void
    let onOpenAuctions: () -> Void

    @State private var selectedUnit: LineupUnit = .offense
    @State private var activeSwapSlot: LineupSlotKey?
    @State private var inspectedPlayer: PlayerInstance?

    public init(onOpenBinder: @escaping () -> Void, onOpenAuctions: @escaping () -> Void) {
        self.onOpenBinder = onOpenBinder
        self.onOpenAuctions = onOpenAuctions
    }

    public var body: some View {
        VStack(spacing: 0) {
            subNavBar
            ZStack {
                // Dark turf + stadium pitch backdrop
                LinearGradient(
                    colors: [MMTheme.Colors.bg, MMTheme.Colors.turf.opacity(0.65), MMTheme.Colors.bg],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                // Yardage hash markings
                HStack(spacing: 56) {
                    ForEach(0..<10, id: \.self) { _ in
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(width: 1.5)
                    }
                }

                VStack(spacing: 8) {
                    Spacer(minLength: 4)
                    formationPitchView
                    Spacer(minLength: 4)
                    activeBoostStrip
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
        }
        .sheet(item: $activeSwapSlot) { slot in
            BenchSwapSheet(
                slotKey: slot,
                current: store.lineupSlots[slot],
                onSwap: { instId in
                    store.swapLineupSlot(slot, with: instId)
                    activeSwapSlot = nil
                },
                onInspect: { inst in
                    activeSwapSlot = nil
                    inspectedPlayer = inst
                }
            )
            .environmentObject(store)
        }
        .overlay {
            if let inst = inspectedPlayer {
                CardInspectorModal(
                    instance: inst,
                    onAuction: {
                        inspectedPlayer = nil
                        onOpenAuctions()
                    },
                    onDismiss: { inspectedPlayer = nil }
                )
                .environmentObject(store)
            }
        }
    }

    private var subNavBar: some View {
        HStack(spacing: 8) {
            ForEach(LineupUnit.allCases, id: \.self) { unit in
                Button {
                    selectedUnit = unit
                } label: {
                    VStack(spacing: 0) {
                        Spacer()
                        Text(unit.rawValue.uppercased())
                            .font(MMTheme.Typography.condensed(13, weight: .heavy))
                            .foregroundStyle(selectedUnit == unit ? MMTheme.Colors.text : MMTheme.Colors.textMuted)
                        Spacer()
                        Rectangle()
                            .fill(selectedUnit == unit ? MMTheme.Colors.accentText : .clear)
                            .frame(height: 2.5)
                    }
                    .padding(.horizontal, 12)
                }
            }

            Spacer()

            HStack(spacing: 12) {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("OFF \(store.profile.offenseOvr) · DEF \(store.profile.defenseOvr) · ST \(store.profile.specialOvr)")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    if !store.computedOvr.activeBoosts.isEmpty {
                        Text("\(store.computedOvr.activeBoosts.count) TEAM BOOSTS ACTIVE")
                            .font(MMTheme.Typography.mono(8.5, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.successText)
                    }
                }

                MMButton("BEST LINEUP", variant: .success) {
                    store.updateBestLineup()
                }
                Rectangle().fill(MMTheme.Colors.border).frame(width: 1, height: 22)
                MMButton("VIEW ITEMS", variant: .metallic(underline: nil)) {
                    onOpenBinder()
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: MMTheme.Layout.subNavHeight + 4)
        .background(MMTheme.Colors.surface)
        .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }
    }

    @ViewBuilder
    private var formationPitchView: some View {
        switch selectedUnit {
        case .offense:
            // S07b Staggered Offense: Top 7 Skill/TE/QB + Bottom 5-man O-Line (OT-OG-C-OG-OT)
            VStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .center, spacing: 10) {
                        slotCard(.WR1)
                        slotCard(.TE)
                        slotCard(.QB)
                            .offset(y: -8) // MM16 signature raised QB center
                        slotCard(.HB)
                        slotCard(.FB_FLEX)
                        slotCard(.WR2)
                        slotCard(.WR_TE_FLEX)
                    }
                    .padding(.top, 10)
                    .padding(.horizontal, 8)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        slotCard(.OT1)
                        slotCard(.OG1)
                        slotCard(.C)
                        slotCard(.OG2)
                        slotCard(.OT2)
                    }
                    .padding(.horizontal, 8)
                }
            }

        case .defense:
            // 14 Defense: Top 8 Back-7/Nickel/Dime, Bottom 6 Front
            VStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        slotCard(.CB1)
                        slotCard(.FS)
                        slotCard(.MLB1)
                        slotCard(.MLB_FLEX)
                        slotCard(.SS)
                        slotCard(.CB2)
                        slotCard(.NICKEL)
                        slotCard(.DIME)
                    }
                    .padding(.horizontal, 8)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        slotCard(.DE1)
                        slotCard(.DT1)
                        slotCard(.OLB1)
                        slotCard(.OLB2)
                        slotCard(.DT2)
                        slotCard(.DE2)
                    }
                    .padding(.horizontal, 8)
                }
            }

        case .specialTeams:
            // S07c 4 Centered Full-Scale Special Teams Cards
            HStack(spacing: 22) {
                slotCard(.K, scale: 1.0)
                slotCard(.P, scale: 1.0)
                slotCard(.KR, scale: 1.0)
                slotCard(.PR, scale: 1.0)
            }
        }
    }

    private func slotCard(_ key: LineupSlotKey, scale: CGFloat = 0.78) -> some View {
        let inst = store.lineupSlots[key]
        let tpl = inst.map { SeedTeamsAndPlayers.template($0.templateId) }
        let boostedOvr = store.computedOvr.effectiveOvrBySlot[key] ?? (tpl?.baseOvr ?? 0)
        let cardW = 84 * scale
        let cardH = 116 * scale

        return VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                Button {
                    activeSwapSlot = key
                } label: {
                    if let tpl {
                        let team = SeedTeamsAndPlayers.team(abbr: tpl.teamAbbr)
                        MMPlayerCard(
                            firstName: tpl.firstName,
                            lastName: tpl.lastName,
                            position: tpl.position.rawValue,
                            ovr: boostedOvr,
                            tier: tpl.tier,
                            teamAbbr: tpl.teamAbbr,
                            jerseyNumber: tpl.jerseyNumber,
                            programName: tpl.programName,
                            primaryHex: team.primaryHex,
                            secondaryHex: team.secondaryHex,
                            headshotUrl: tpl.headshotUrl
                        )
                        .scaleEffect(scale)
                        .frame(width: cardW, height: cardH)
                    } else {
                        VStack(spacing: 4) {
                            Image(systemName: "plus.circle")
                                .font(.system(size: 16))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                            Text("EMPTY")
                                .font(MMTheme.Typography.condensed(9, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                        }
                        .frame(width: cardW, height: cardH)
                        .background(MMTheme.Colors.surface.opacity(0.85))
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, style: StrokeStyle(lineWidth: 1, dash: [4])))
                    }
                }
                .buttonStyle(.plain)

                if let inst {
                    Button {
                        inspectedPlayer = inst
                    } label: {
                        Text("i")
                            .font(MMTheme.Typography.mono(8, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                            .frame(width: 16, height: 16)
                            .background(MMTheme.Colors.bg.opacity(0.85))
                            .overlay(Circle().stroke(MMTheme.Colors.border, lineWidth: 1))
                            .clipShape(Circle())
                    }
                    .offset(x: 4, y: -4)
                }
            }

            Text(key.displayLabel)
                .font(MMTheme.Typography.condensed(9.5, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(MMTheme.Colors.bg.opacity(0.82))
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 0.7))
        }
    }

    private var activeBoostStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Text("ACTIVE BOOSTS:")
                    .font(MMTheme.Typography.condensed(10, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                if store.computedOvr.activeBoosts.isEmpty {
                    Text("Equip Flashback, Legend, or Mobile Master stars to boost team stats.")
                        .font(MMTheme.Typography.condensed(10, weight: .medium))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                } else {
                    ForEach(Array(store.computedOvr.activeBoosts.enumerated()), id: \.offset) { _, boost in
                        Text("+\(boost.amount) \(boost.stat.rawValue) (\(boost.sourceName))")
                            .font(MMTheme.Typography.mono(9.5, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.successText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(MMTheme.Colors.surface)
                            .overlay(Rectangle().stroke(MMTheme.Colors.success, lineWidth: 1))
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(MMTheme.Colors.surface.opacity(0.9))
        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
    }
}

// MARK: - Swap Bench Sheet with Side-by-Side Comparison

private struct BenchSwapSheet: View {
    @EnvironmentObject private var store: GameStore
    let slotKey: LineupSlotKey
    let current: PlayerInstance?
    let onSwap: (UUID) -> Void
    let onInspect: (PlayerInstance) -> Void

    private var eligibleBench: [PlayerInstance] {
        store.playerInstances
            .filter { $0.status == .bench && slotKey.accepts(SeedTeamsAndPlayers.template($0.templateId).position) }
            .sorted { SeedTeamsAndPlayers.template($0.templateId).baseOvr > SeedTeamsAndPlayers.template($1.templateId).baseOvr }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("REPLACE \(slotKey.displayLabel)")
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                if let current {
                    let curTpl = SeedTeamsAndPlayers.template(current.templateId)
                    Text("CURRENT STARTER: \(curTpl.fullName.uppercased()) (\(curTpl.baseOvr) OVR)")
                        .font(MMTheme.Typography.mono(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.warningText)
                }
            }

            if eligibleBench.isEmpty {
                Spacer()
                Text("No eligible bench players for \(slotKey.displayLabel). Open packs in the Store or bid in Auctions!")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                Spacer()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(eligibleBench) { cand in
                            let tpl = SeedTeamsAndPlayers.template(cand.templateId)
                            let curOvr = current.map { SeedTeamsAndPlayers.template($0.templateId).baseOvr } ?? 0
                            let delta = tpl.baseOvr - curOvr

                            VStack(spacing: 6) {
                                MMPlayerCard(template: tpl, showHighUpgrade: delta > 0)
                                Text(delta >= 0 ? "+\(delta) OVR" : "\(delta) OVR")
                                    .font(MMTheme.Typography.mono(10, weight: .bold))
                                    .foregroundStyle(delta > 0 ? MMTheme.Colors.successText : (delta < 0 ? MMTheme.Colors.dangerText : MMTheme.Colors.textMuted))

                                HStack(spacing: 4) {
                                    MMButton("EQUIP", variant: delta > 0 ? .success : .primary) {
                                        onSwap(cand.id)
                                    }
                                    MMButton("INFO", variant: .metallic(underline: nil)) {
                                        onInspect(cand)
                                    }
                                }
                            }
                            .padding(8)
                            .background(MMTheme.Colors.surfaceRaised)
                            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MMTheme.Colors.surface)
    }
}

// MARK: - S08 Flippable 3D Card Inspector Modal

public struct CardInspectorModal: View {
    @EnvironmentObject private var store: GameStore
    let instance: PlayerInstance
    let onAuction: () -> Void
    let onDismiss: () -> Void

    @State private var flipped = false

    private var tpl: PlayerTemplate { SeedTeamsAndPlayers.template(instance.templateId) }
    private var team: NFLTeam { SeedTeamsAndPlayers.team(abbr: tpl.teamAbbr) }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea().onTapGesture { onDismiss() }

            HStack(spacing: 22) {
                // Interactive 3D Flippable Card
                ZStack {
                    if !flipped {
                        MMPlayerCard(template: tpl)
                            .scaleEffect(1.55)
                            .frame(width: 132, height: 182)
                    } else {
                        cardBackView
                            .frame(width: 165, height: 220)
                            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    }
                }
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                .onTapGesture {
                    withAnimation(Animation.easeInOut(duration: 0.32)) {
                        flipped.toggle()
                    }
                }

                // Detailed Stat Comparison & Actions
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(tpl.fullName.uppercased()) #\(tpl.jerseyNumber)")
                                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("\(tpl.programName) · \(tpl.era.rawValue) · \(team.fullName)")
                                .font(MMTheme.Typography.condensed(11, weight: .bold))
                                .foregroundStyle(tpl.tier.color)
                        }
                        Spacer()
                        Button("FLIP") {
                            withAnimation(Animation.easeInOut(duration: 0.32)) { flipped.toggle() }
                        }
                        .font(MMTheme.Typography.condensed(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.accentText)
                    }

                    if let stat = tpl.boostStat, tpl.boostAmount > 0 {
                        Text("TEAM BOOST: +\(tpl.boostAmount) \(stat.rawValue) TO ALL LINEUP PLAYERS")
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.successText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(MMTheme.Colors.turf)
                            .overlay(Rectangle().stroke(MMTheme.Colors.successText, lineWidth: 1))
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 6) {
                        statTile("SPD", tpl.stats[.SPD])
                        statTile("STR", tpl.stats[.STR])
                        statTile("AGI", tpl.stats[.AGI])
                        statTile("ACC", tpl.stats[.ACC])
                        statTile("AWR", tpl.stats[.AWR])
                        statTile("CAT", tpl.stats[.CAT])
                        statTile("THP", tpl.stats[.THP])
                        statTile("TAK", tpl.stats[.TAK])
                    }

                    HStack(spacing: 8) {
                        if instance.status == .bench && tpl.isAuctionable {
                            MMButton("SELL IN AUCTIONS", variant: .primary) {
                                onAuction()
                            }
                        }
                        if instance.status == .bench {
                            MMButton("QUICKSELL (\(tpl.quicksellCoins.formatted()))", variant: .danger) {
                                _ = store.quicksell(playerIds: [instance.id], collectibleIds: [])
                                onDismiss()
                            }
                        }
                        Spacer()
                        MMButton("CLOSE", variant: .metallic(underline: nil)) {
                            onDismiss()
                        }
                    }
                }
                .frame(width: 390)
            }
            .padding(20)
            .background(MMTheme.Colors.surface)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
        }
    }

    private var cardBackView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 24)
                Spacer()
                Text("#\(tpl.jerseyNumber) \(tpl.position.rawValue)")
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(tpl.tier.color)
            }
            Text(tpl.fullName.uppercased())
                .font(MMTheme.Typography.condensed(14, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text(tpl.era.rawValue)
                .font(MMTheme.Typography.condensed(10, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)
            Divider().background(MMTheme.Colors.border)
            Text("Status: \(instance.status.rawValue.uppercased())")
                .font(MMTheme.Typography.mono(10, weight: .bold))
                .foregroundStyle(MMTheme.Colors.textMuted)
            Text("Auctionable: \(tpl.isAuctionable ? "YES" : "NO")")
                .font(MMTheme.Typography.mono(10, weight: .bold))
                .foregroundStyle(tpl.isAuctionable ? MMTheme.Colors.successText : MMTheme.Colors.dangerText)
            Text("Quicksell: \(tpl.quicksellCoins.formatted())")
                .font(MMTheme.Typography.mono(10, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)
            Spacer()
            Text("Tap card to flip front")
                .font(MMTheme.Typography.condensed(9, weight: .bold))
                .foregroundStyle(MMTheme.Colors.textMuted)
        }
        .padding(10)
        .background(MMTheme.Colors.surfaceRaised)
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(tpl.tier.color, lineWidth: 2))
    }

    private func statTile(_ label: String, _ val: Int) -> some View {
        HStack {
            Text(label)
                .font(MMTheme.Typography.condensed(10, weight: .bold))
                .foregroundStyle(MMTheme.Colors.textMuted)
            Spacer()
            Text("\(val)")
                .font(MMTheme.Typography.mono(11, weight: .bold))
                .foregroundStyle(val >= 90 ? MMTheme.Colors.successText : MMTheme.Colors.text)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(MMTheme.Colors.bg)
        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
    }
}

// MARK: - S09 Binder / My Items

public struct BinderView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenSets: () -> Void
    let onOpenAuctions: () -> Void

    @State private var tab = "Players"
    @State private var searchText = ""
    @State private var tierFilter: MMCardTier?
    @State private var selectedIds: Set<UUID> = []
    @State private var inspected: PlayerInstance?

    public init(onOpenSets: @escaping () -> Void, onOpenAuctions: @escaping () -> Void) {
        self.onOpenSets = onOpenSets
        self.onOpenAuctions = onOpenAuctions
    }

    private var benchPlayers: [PlayerInstance] {
        store.playerInstances
            .filter { inst in
                guard inst.status == .bench else { return false }
                let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                if let tierFilter, tpl.tier != tierFilter { return false }
                if !searchText.isEmpty && !tpl.fullName.localizedCaseInsensitiveContains(searchText) && !tpl.teamAbbr.localizedCaseInsensitiveContains(searchText) {
                    return false
                }
                return true
            }
            .sorted { SeedTeamsAndPlayers.template($0.templateId).baseOvr > SeedTeamsAndPlayers.template($1.templateId).baseOvr }
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                ForEach(["Players", "Collectibles"], id: \.self) { t in
                    MMButton(t, variant: tab == t ? .primary : .metallic(underline: nil)) { tab = t }
                }

                // Styled Dark Search Box (No white .roundedBorder!)
                ZStack(alignment: .leading) {
                    if searchText.isEmpty {
                        Text("Search player or team...")
                            .font(MMTheme.Typography.condensed(12, weight: .medium))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                            .padding(.horizontal, 10)
                    }
                    TextField("", text: $searchText)
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                }
                .frame(width: 190)
                .background(MMTheme.Colors.bg)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        Button("ALL") { tierFilter = nil }
                            .font(MMTheme.Typography.condensed(10, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(tierFilter == nil ? MMTheme.Colors.accent : MMTheme.Colors.surfaceRaised)
                            .foregroundStyle(MMTheme.Colors.text)
                        ForEach(MMCardTier.allCases, id: \.self) { tier in
                            Button(tier.rawValue.uppercased()) { tierFilter = tier }
                                .font(MMTheme.Typography.condensed(10, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(tierFilter == tier ? tier.color : MMTheme.Colors.surfaceRaised)
                                .foregroundStyle(tier == .silver ? MMTheme.Colors.onModalChrome : MMTheme.Colors.text)
                        }
                    }
                }

                if !selectedIds.isEmpty {
                    MMButton("QUICKSELL (\(selectedIds.count))", variant: .danger) {
                        _ = store.quicksell(playerIds: Array(selectedIds), collectibleIds: [])
                        selectedIds.removeAll()
                    }
                }
                MMButton("SETS", variant: .metallic(underline: nil)) { onOpenSets() }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            ScrollView {
                if tab == "Players" {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 94), spacing: 10)], spacing: 10) {
                        ForEach(benchPlayers) { inst in
                            let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                            let isSel = selectedIds.contains(inst.id)
                            VStack(spacing: 4) {
                                MMPlayerCard(template: tpl, showHighUpgrade: store.isUpgradeOverLineup(tpl))
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(isSel ? MMTheme.Colors.dangerText : .clear, lineWidth: 2))
                                    .onTapGesture { inspected = inst }
                                    .onLongPressGesture {
                                        if isSel { _ = selectedIds.remove(inst.id) } else { _ = selectedIds.insert(inst.id) }
                                    }
                                Button(isSel ? "SELECTED" : "QS \(tpl.quicksellCoins)") {
                                    if isSel { _ = selectedIds.remove(inst.id) } else { _ = selectedIds.insert(inst.id) }
                                }
                                .font(MMTheme.Typography.mono(8.5, weight: .bold))
                                .foregroundStyle(isSel ? MMTheme.Colors.dangerText : MMTheme.Colors.textMuted)
                            }
                        }
                    }
                    .padding(14)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 10)], spacing: 10) {
                        ForEach(SeedCatalogs.collectibles) { col in
                            let qty = store.collectibles[col.id] ?? 0
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(col.title.uppercased())
                                        .font(MMTheme.Typography.condensed(12, weight: .heavy))
                                        .foregroundStyle(col.tier.color)
                                    Spacer()
                                    Text("x\(qty)")
                                        .font(MMTheme.Typography.mono(13, weight: .bold))
                                        .foregroundStyle(qty > 0 ? MMTheme.Colors.text : MMTheme.Colors.textMuted)
                                }
                                Text(col.description)
                                    .font(MMTheme.Typography.condensed(10, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                                    .lineLimit(2)
                                Spacer()
                                HStack {
                                    if qty > 0 && col.quicksellCoins > 0 {
                                        MMButton("QS \(col.quicksellCoins)", variant: .danger) {
                                            _ = store.quicksell(playerIds: [], collectibleIds: [col.id])
                                        }
                                    }
                                    Spacer()
                                    MMButton("USE IN SETS", variant: .metallic(underline: nil)) {
                                        onOpenSets()
                                    }
                                }
                            }
                            .padding(10)
                            .frame(height: 112)
                            .background(MMTheme.Colors.surfaceRaised)
                            .overlay(Rectangle().stroke(qty > 0 ? col.tier.color : MMTheme.Colors.border, lineWidth: 1))
                        }
                    }
                    .padding(14)
                }
            }
        }
        .overlay {
            if let inst = inspected {
                CardInspectorModal(instance: inst, onAuction: {
                    inspected = nil
                    onOpenAuctions()
                }, onDismiss: { inspected = nil })
                .environmentObject(store)
            }
        }
    }
}

extension LineupSlotKey: Identifiable {
    public var id: String { rawValue }
}
