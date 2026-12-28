import Foundation
import Combine

@MainActor
public protocol GameDataRepository: AnyObject {
    func setDisplayName(_ name: String)
    func selectFavoriteTeam(_ teamAbbr: String)
    func openPack(_ packId: String, useCash: Bool) -> [PackRevealItem]?
    func updateBestLineup()
    func swapLineupSlot(_ slotKey: LineupSlotKey, with instanceId: UUID)
    func quicksell(playerIds: [UUID], collectibleIds: [String]) -> Int
    func postAuction(playerId: UUID, startPrice: Int, buyNowPrice: Int, durationHours: Int) -> Bool
    func bidOnAuction(_ listingId: UUID, amount: Int) -> Bool
    func buyNowAuction(_ listingId: UUID) -> Bool
    func claimAuction(_ listingId: UUID)
    func autoAddSet(_ setId: String)
    func claimSet(_ setId: String) -> [PackRevealItem]?
}

@MainActor
public final class GameStore: ObservableObject, GameDataRepository {
    private struct SaveSnapshot: Codable {
        var profile: UserProfile
        var playerInstances: [PlayerInstance]
        var lineupSlotIds: [String: UUID]
        var collectibles: [String: Int]
        var setProgress: [String: SetProgressState]
        var completedLiveEventIds: [String]
        var auctionListings: [AuctionListing]
        var gameplanPlayIds: [String]
        var h2hMatches: [H2HMatch]
        var seasonCampaign: SeasonCampaign?
        var league: LeagueState?
        var inbox: [InboxItem]
        var achievements: [AchievementGoal]
    }

    @Published public var isAuthenticated: Bool = false
    @Published public var profile: UserProfile
    @Published public var playerInstances: [PlayerInstance] = []
    @Published public var lineupSlots: [LineupSlotKey: PlayerInstance] = [:]
    @Published public var computedOvr: ComputedLineupResult
    @Published public var collectibles: [String: Int] = [:]
    @Published public var setProgress: [String: SetProgressState] = [:]
    @Published public var completedLiveEventIds: Set<String> = []
    @Published public var auctionListings: [AuctionListing] = []
    @Published public var gameplanPlayIds: [String] = []
    @Published public var h2hMatches: [H2HMatch] = []
    @Published public var seasonCampaign: SeasonCampaign?
    @Published public var league: LeagueState?
    @Published public var inbox: [InboxItem] = []
    @Published public var achievements: [AchievementGoal] = SeedCatalogs.achievements

    @Published public var toastMessage: (title: String, body: String, isWarning: Bool)?
    @Published public var levelUpBanner: Int?
    @Published public var pendingPackReveal: (title: String, items: [PackRevealItem])?

    private let currentUserId = "local-player"
    private var regenTimer: Timer?
    private let sqlite = LocalSQLiteDatabase()
    private let snapshotKey = "main_profile_v1"

    public init() {
        let defaultProfile = UserProfile(
            uidDisplay: String(Int.random(in: 100_000_000...999_999_999)),
            displayName: "GRIDIRON_16",
            favoriteTeamAbbr: "KC",
            linkedProvider: "Guest",
            onboardingStep: .enterName,
            level: 1,
            xp: 0,
            staminaCurrent: 20,
            staminaMax: 20,
            staminaUpdatedAt: Date(),
            coins: 25_000,
            maddenCash: 350,
            fansTotal: 0,
            teamOvr: 61,
            offenseOvr: 61,
            defenseOvr: 61,
            specialOvr: 61,
            controlPrefs: ControlPreferences()
        )
        self.profile = defaultProfile
        self.computedOvr = OVRBoostEngine.compute(slots: [:])

        if !loadFromDatabase() {
            seedInitialMarketplaceAndInbox()
        } else {
            refreshStaminaFromClock()
        }
        startRegenTimer()
    }

    deinit {
        regenTimer?.invalidate()
    }

    // MARK: - Auth & Onboarding (S01, S01b, S02b, S02, S12b)
    public func signIn(provider: String) {
        profile.linkedProvider = provider
        if provider == "Linked" {
            profile.coins += 250
        }
        isAuthenticated = true
        saveToDatabase()
    }

    public func setDisplayName(_ name: String) {
        let clean = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(14))
        profile.displayName = clean.isEmpty ? "GRIDIRON_16" : clean.uppercased()
        profile.onboardingStep = .pickTeam
        saveToDatabase()
    }

    public func linkAccount(provider: String) {
        profile.linkedProvider = provider
        showToast("Profile Linked", "Saved local UID \(profile.uidDisplay) with \(provider).")
        saveToDatabase()
    }

    public func selectFavoriteTeam(_ teamAbbr: String) {
        profile.favoriteTeamAbbr = teamAbbr
        profile.onboardingStep = .starterPack

        let starterTemplateIds: [String] = [
            "b_qb_1", "b_hb_1", "b_fb_1", "b_wr_1", "b_wr_2", "b_te_1", "s_wr_2",
            "b_ot_1", "s_ot_1", "b_og_1", "s_og_1", "b_c_1",
            "b_de_1", "s_de_1", "b_dt_1", "s_dt_1", "b_olb_1", "s_olb_1", "b_mlb_1", "s_mlb_1",
            "b_cb_1", "s_cb_1", "b_cb_1", "s_cb_1", "b_s_1", "s_s_1",
            "b_k_1", "b_p_1", "b_kr_1", "b_pr_1"
        ]
        playerInstances = starterTemplateIds.map { PlayerInstance(templateId: $0, status: .bench) }
        updateBestLineup()
        if let starterItems = openPack("pack_starter", useCash: false, free: true) {
            pendingPackReveal = ("Welcome Pack", starterItems)
        }
        startNewSeason()
        saveToDatabase()
    }

    public func completeStarterPackOnboarding() {
        profile.onboardingStep = .introDrill
        saveToDatabase()
    }

    public func completeTutorialDrill() {
        profile.onboardingStep = .complete
        awardRewards(coins: 2_500, xp: 150, collectibleId: "trophy_bronze")
        saveToDatabase()
    }

    // MARK: - Stamina & XP Level-Up
    public func refreshStaminaFromClock() {
        let regenInterval: TimeInterval = 600
        let elapsed = Date().timeIntervalSince(profile.staminaUpdatedAt)
        if elapsed >= regenInterval && profile.staminaCurrent < profile.staminaMax {
            let gained = Int(elapsed / regenInterval)
            profile.staminaCurrent = min(profile.staminaMax, profile.staminaCurrent + gained)
            profile.staminaUpdatedAt = profile.staminaUpdatedAt.addingTimeInterval(Double(gained) * regenInterval)
        } else if profile.staminaCurrent >= profile.staminaMax {
            profile.staminaUpdatedAt = Date()
        }
    }

    public var staminaCountdownText: String {
        guard profile.staminaCurrent < profile.staminaMax else { return "FULL" }
        let elapsed = Date().timeIntervalSince(profile.staminaUpdatedAt)
        let rem = max(0, 600 - Int(elapsed.truncatingRemainder(dividingBy: 600)))
        return String(format: "%02d:%02d", rem / 60, rem % 60)
    }

    public func spendStamina(_ cost: Int) -> Bool {
        refreshStaminaFromClock()
        guard profile.staminaCurrent >= cost else { return false }
        if profile.staminaCurrent == profile.staminaMax {
            profile.staminaUpdatedAt = Date()
        }
        profile.staminaCurrent -= cost
        saveToDatabase()
        return true
    }

    public func refillStaminaWithCash() -> Bool {
        let cost = 99
        guard profile.maddenCash >= cost else { return false }
        profile.maddenCash -= cost
        profile.staminaCurrent = profile.staminaMax
        profile.staminaUpdatedAt = Date()
        showToast("Stamina Refilled", "Stamina restored to \(profile.staminaMax)/\(profile.staminaMax).")
        saveToDatabase()
        return true
    }

    public func awardRewards(coins: Int = 0, cash: Int = 0, xp: Int = 0, collectibleId: String? = nil, playerTemplateId: String? = nil) {
        profile.coins += coins
        profile.maddenCash += cash
        profile.xp += xp

        if let cid = collectibleId {
            collectibles[cid, default: 0] += 1
        }
        if let pid = playerTemplateId {
            playerInstances.append(PlayerInstance(templateId: pid, status: .bench))
        }

        while profile.xp >= profile.xpToNextLevel && profile.level < 50 {
            profile.xp -= profile.xpToNextLevel
            profile.level += 1
            profile.staminaMax = min(50, 20 + profile.level - 1)
            profile.staminaCurrent = profile.staminaMax
            profile.staminaUpdatedAt = Date()
            profile.coins += 1_000
            levelUpBanner = profile.level
        }
        saveToDatabase()
    }

    // MARK: - Lineup & Binder
    public func updateBestLineup() {
        for idx in playerInstances.indices where playerInstances[idx].status == .roster {
            playerInstances[idx].status = .bench
        }
        let best = OVRBoostEngine.bestLineup(allPlayers: playerInstances)
        lineupSlots = best
        let slottedIds = Set(best.values.map { $0.id })
        for idx in playerInstances.indices where slottedIds.contains(playerInstances[idx].id) {
            playerInstances[idx].status = .roster
        }
        recomputeTeamOvr()
        saveToDatabase()
    }

    public func swapLineupSlot(_ slotKey: LineupSlotKey, with instanceId: UUID) {
        guard let newIdx = playerInstances.firstIndex(where: { $0.id == instanceId }),
              playerInstances[newIdx].status == .bench else { return }

        if let old = lineupSlots[slotKey],
           let oldIdx = playerInstances.firstIndex(where: { $0.id == old.id }) {
            playerInstances[oldIdx].status = .bench
        }
        playerInstances[newIdx].status = .roster
        lineupSlots[slotKey] = playerInstances[newIdx]
        recomputeTeamOvr()
        saveToDatabase()
    }

    private func recomputeTeamOvr() {
        let res = OVRBoostEngine.compute(slots: lineupSlots)
        computedOvr = res
        profile.teamOvr = res.teamOvr
        profile.offenseOvr = res.offenseOvr
        profile.defenseOvr = res.defenseOvr
        profile.specialOvr = res.specialOvr
    }

    public func isUpgradeOverLineup(_ tpl: PlayerTemplate) -> Bool {
        let matching = LineupSlotKey.allCases.filter { $0.accepts(tpl.position) }
        return matching.contains { slot in
            guard let cur = lineupSlots[slot] else { return true }
            return tpl.baseOvr > SeedTeamsAndPlayers.template(cur.templateId).baseOvr
        }
    }

    public func quicksell(playerIds: [UUID], collectibleIds: [String]) -> Int {
        var total = 0
        for pid in playerIds {
            guard let idx = playerInstances.firstIndex(where: { $0.id == pid }),
                  playerInstances[idx].status == .bench else { continue }
            let tpl = SeedTeamsAndPlayers.template(playerInstances[idx].templateId)
            total += tpl.quicksellCoins
            playerInstances[idx].status = .quicksold
        }
        for cid in collectibleIds {
            let qty = collectibles[cid] ?? 0
            if qty > 0 {
                total += SeedCatalogs.collectible(cid).quicksellCoins
                collectibles[cid] = qty - 1
            }
        }
        profile.coins += total
        if total > 0 {
            showToast("Quicksold Items", "Earned \(total.formatted()) Coins.")
        }
        saveToDatabase()
        return total
    }

    // MARK: - Store & Multi-Era Packs
    public func openPack(_ packId: String, useCash: Bool) -> [PackRevealItem]? {
        openPack(packId, useCash: useCash, free: false)
    }

    public func openPack(_ packId: String, useCash: Bool, free: Bool) -> [PackRevealItem]? {
        let def = SeedCatalogs.pack(packId)
        if !free {
            if useCash {
                guard let c = def.costCash, profile.maddenCash >= c else { return nil }
                profile.maddenCash -= c
            } else {
                guard let c = def.costCoins, profile.coins >= c else { return nil }
                profile.coins -= c
            }
        }

        let all = SeedTeamsAndPlayers.players
        let eraMatches = def.eraFilter != nil ? all.filter { $0.era == def.eraFilter } : all
        let elites = eraMatches.filter { $0.tier == .elite || $0.tier == .master }
        let golds = all.filter { $0.tier == .gold }
        let silvers = all.filter { $0.tier == .silver }
        let bronzes = all.filter { $0.tier == .bronze }

        var pulled: [PackRevealItem] = []

        if def.guaranteedElite, let pick = elites.randomElement() {
            let inst = PlayerInstance(templateId: pick.id, status: .bench)
            playerInstances.append(inst)
            pulled.append(.player(inst))
        }

        for _ in 0..<def.guaranteedGoldCount {
            let pool = Double.random(in: 0...1) < 0.14 && !elites.isEmpty ? elites : golds
            if let pick = pool.randomElement() {
                let inst = PlayerInstance(templateId: pick.id, status: .bench)
                playerInstances.append(inst)
                pulled.append(.player(inst))
            }
        }

        while pulled.count < def.cardCount {
            let roll = Double.random(in: 0...1)
            let pool: [PlayerTemplate]
            if roll < 0.05 { pool = elites }
            else if roll < 0.25 { pool = golds }
            else if roll < 0.65 { pool = silvers }
            else { pool = bronzes }

            if let pick = pool.randomElement() {
                let inst = PlayerInstance(templateId: pick.id, status: .bench)
                playerInstances.append(inst)
                pulled.append(.player(inst))
            }
        }

        for _ in 0..<def.trophyCount {
            let roll = Double.random(in: 0...1)
            let tid = roll < 0.10 ? "trophy_elite" : (roll < 0.34 ? "trophy_gold" : (roll < 0.68 ? "trophy_silver" : "trophy_bronze"))
            collectibles[tid, default: 0] += 1
            pulled.append(.collectible(templateId: tid, quantity: 1))
        }

        incrementAchievement("daily_pack", by: 1)
        saveToDatabase()
        return pulled
    }

    // MARK: - Sets Hub & Set Detail
    public func slotEligibleItem(_ setId: String, req: SetRequirement) {
        guard let set = SeedCatalogs.sets.first(where: { $0.id == setId }) else { return }
        var prog = setProgress[setId] ?? SetProgressState()
        if !set.isRepeatable && prog.completionsCount > 0 { return }
        if prog.slottedPlayerIds[req.slotIndex] != nil || prog.slottedCollectibles[req.slotIndex] != nil { return }

        if req.kind == "collectible" {
            let targetId = req.requiredTemplateId ?? SeedCatalogs.collectibles.first(where: {
                $0.category == req.requiredCategory && $0.tier == req.requiredTier
            })?.id
            if let tid = targetId, (collectibles[tid] ?? 0) > 0 {
                collectibles[tid] = (collectibles[tid] ?? 1) - 1
                prog.slottedCollectibles[req.slotIndex] = tid
            }
        } else if req.kind == "player" {
            if let idx = playerInstances.firstIndex(where: { inst in
                inst.status == .bench && SeedTeamsAndPlayers.template(inst.templateId).tier == (req.requiredTier ?? .gold)
            }) {
                playerInstances[idx].status = .setLocked
                prog.slottedPlayerIds[req.slotIndex] = playerInstances[idx].id
            }
        }
        setProgress[setId] = prog
        saveToDatabase()
    }

    public func autoAddSet(_ setId: String) {
        guard let set = SeedCatalogs.sets.first(where: { $0.id == setId }) else { return }
        for req in set.requirements {
            slotEligibleItem(setId, req: req)
        }
    }

    public func unslotSet(_ setId: String, slotIndex: Int) {
        guard var prog = setProgress[setId] else { return }
        if let pid = prog.slottedPlayerIds.removeValue(forKey: slotIndex),
           let idx = playerInstances.firstIndex(where: { $0.id == pid }) {
            playerInstances[idx].status = .bench
        }
        if let tid = prog.slottedCollectibles.removeValue(forKey: slotIndex) {
            collectibles[tid, default: 0] += 1
        }
        setProgress[setId] = prog
        saveToDatabase()
    }

    public func claimSet(_ setId: String) -> [PackRevealItem]? {
        guard let set = SeedCatalogs.sets.first(where: { $0.id == setId }),
              var prog = setProgress[setId] else { return nil }
        let filledCount = prog.slottedPlayerIds.count + prog.slottedCollectibles.count
        guard filledCount == set.requirements.count else { return nil }

        for pid in prog.slottedPlayerIds.values {
            if let idx = playerInstances.firstIndex(where: { $0.id == pid }) {
                playerInstances[idx].status = .quicksold
            }
        }
        prog.slottedPlayerIds.removeAll()
        prog.slottedCollectibles.removeAll()
        prog.completionsCount += 1
        prog.lastCompletedAt = Date()
        setProgress[setId] = prog

        awardRewards(coins: set.rewardCoins, xp: 150, playerTemplateId: set.rewardPlayerTemplateId)
        incrementAchievement("master_sets_3", by: 1)

        if let packId = set.rewardPackId {
            return openPack(packId, useCash: false, free: true)
        } else if let tplId = set.rewardPlayerTemplateId,
                  let inst = playerInstances.last(where: { $0.templateId == tplId }) {
            return [.player(inst)]
        }
        showToast("Set Completed!", "\(set.title) claimed.")
        saveToDatabase()
        return nil
    }

    // MARK: - Auction House
    public func postAuction(playerId: UUID, startPrice: Int, buyNowPrice: Int, durationHours: Int) -> Bool {
        guard let idx = playerInstances.firstIndex(where: { $0.id == playerId }),
              playerInstances[idx].status == .bench else { return false }
        let tpl = SeedTeamsAndPlayers.template(playerInstances[idx].templateId)
        guard tpl.isAuctionable, startPrice >= 100, buyNowPrice > startPrice else { return false }

        playerInstances[idx].status = .auction
        let listing = AuctionListing(
            id: UUID(),
            sellerId: currentUserId,
            sellerName: profile.displayName,
            isPlayer: true,
            playerInstance: playerInstances[idx],
            playerTemplateId: tpl.id,
            collectibleTemplateId: nil,
            itemName: tpl.fullName,
            itemTier: tpl.tier,
            itemPosition: tpl.position,
            itemTeamAbbr: tpl.teamAbbr,
            itemOvr: tpl.baseOvr,
            startPrice: startPrice,
            currentBid: nil,
            buyNowPrice: buyNowPrice,
            highestBidderId: nil,
            durationHours: durationHours,
            expiresAt: Date().addingTimeInterval(Double(durationHours) * 3600),
            status: .active
        )
        auctionListings.insert(listing, at: 0)
        showToast("Auction Posted", "\(tpl.fullName) listed for \(durationHours)h.")
        saveToDatabase()
        return true
    }

    public func bidOnAuction(_ listingId: UUID, amount: Int) -> Bool {
        guard let idx = auctionListings.firstIndex(where: { $0.id == listingId }),
              auctionListings[idx].status == .active,
              auctionListings[idx].sellerId != currentUserId,
              profile.coins >= amount else { return false }
        let minBid = max(auctionListings[idx].startPrice, (auctionListings[idx].currentBid ?? 0) + 100)
        guard amount >= minBid && amount < auctionListings[idx].buyNowPrice else { return false }

        if auctionListings[idx].highestBidderId == currentUserId, let prev = auctionListings[idx].currentBid {
            profile.coins += prev
        }
        profile.coins -= amount
        auctionListings[idx].currentBid = amount
        auctionListings[idx].highestBidderId = currentUserId
        showToast("Bid Placed", "Leading bid on \(auctionListings[idx].itemName) at \(amount.formatted()) Coins.")
        saveToDatabase()
        return true
    }

    public func buyNowAuction(_ listingId: UUID) -> Bool {
        guard let idx = auctionListings.firstIndex(where: { $0.id == listingId }),
              auctionListings[idx].status == .active,
              auctionListings[idx].sellerId != currentUserId else { return false }
        let price = auctionListings[idx].buyNowPrice
        guard profile.coins >= price else { return false }

        if auctionListings[idx].highestBidderId == currentUserId, let prev = auctionListings[idx].currentBid {
            profile.coins += prev
        }
        profile.coins -= price
        auctionListings[idx].currentBid = price
        auctionListings[idx].highestBidderId = currentUserId
        auctionListings[idx].status = .sold
        auctionListings[idx].winnerClaimed = true

        if let tplId = auctionListings[idx].playerTemplateId {
            playerInstances.append(PlayerInstance(templateId: tplId, status: .bench))
        }
        showToast("Auction Won!", "Bought \(auctionListings[idx].itemName) for \(price.formatted()) Coins.")
        saveToDatabase()
        return true
    }

    public func claimAuction(_ listingId: UUID) {
        guard let idx = auctionListings.firstIndex(where: { $0.id == listingId }) else { return }
        let lot = auctionListings[idx]
        if lot.sellerId == currentUserId && !lot.sellerClaimed {
            if lot.status == .sold, let finalPrice = lot.currentBid {
                let netPayout = Int(Double(finalPrice) * 0.90)
                profile.coins += netPayout
                auctionListings[idx].sellerClaimed = true
                showToast("Auction Payout", "Claimed \(netPayout.formatted()) Coins after 10% market tax.")
            } else if lot.status == .expired, let p = lot.playerInstance {
                if let pIdx = playerInstances.firstIndex(where: { $0.id == p.id }) {
                    playerInstances[pIdx].status = .bench
                }
                auctionListings[idx].sellerClaimed = true
            }
        } else if lot.highestBidderId == currentUserId && lot.status == .sold && !lot.winnerClaimed {
            if let tplId = lot.playerTemplateId {
                playerInstances.append(PlayerInstance(templateId: tplId, status: .bench))
            }
            auctionListings[idx].winnerClaimed = true
        }
        saveToDatabase()
    }

    public func refreshBotAuctionMarket() {
        let now = Date()
        for i in auctionListings.indices where auctionListings[i].status == .active {
            if auctionListings[i].expiresAt <= now {
                auctionListings[i].status = auctionListings[i].highestBidderId != nil ? .sold : .expired
            } else if auctionListings[i].sellerId == currentUserId && Double.random(in: 0...1) < 0.35 {
                let bin = auctionListings[i].buyNowPrice
                let nextBid = max(auctionListings[i].startPrice, (auctionListings[i].currentBid ?? 0) + 500)
                if nextBid < bin {
                    if auctionListings[i].highestBidderId == currentUserId, let prev = auctionListings[i].currentBid {
                        profile.coins += prev
                        toastMessage = ("Outbid Alert", "Refunded \(prev.formatted()) Coins on \(auctionListings[i].itemName).", true)
                    }
                    auctionListings[i].currentBid = nextBid
                    auctionListings[i].highestBidderId = "bot-bidder"
                }
            }
        }

        let activeCount = auctionListings.filter { $0.status == .active }.count
        if activeCount < 14 {
            let auctionables = SeedTeamsAndPlayers.players.filter { $0.isAuctionable }
            for _ in activeCount..<16 {
                guard let tpl = auctionables.randomElement() else { continue }
                let basePrice = tpl.tier == .master ? 450_000 : (tpl.tier == .elite ? max(15_000, (tpl.baseOvr - 80) * 8_500) : (tpl.tier == .gold ? 3_500 : 800))
                let bin = Int(Double(basePrice) * Double.random(in: 1.15...1.6))
                auctionListings.append(AuctionListing(
                    id: UUID(),
                    sellerId: "bot-market",
                    sellerName: "AH Bot",
                    isPlayer: true,
                    playerInstance: nil,
                    playerTemplateId: tpl.id,
                    collectibleTemplateId: nil,
                    itemName: tpl.fullName,
                    itemTier: tpl.tier,
                    itemPosition: tpl.position,
                    itemTeamAbbr: tpl.teamAbbr,
                    itemOvr: tpl.baseOvr,
                    startPrice: basePrice,
                    currentBid: Bool.random() ? basePrice : nil,
                    buyNowPrice: bin,
                    highestBidderId: nil,
                    durationHours: 4,
                    expiresAt: Date().addingTimeInterval(Double.random(in: 1800...14400)),
                    status: .active
                ))
            }
        }
        saveToDatabase()
    }

    // MARK: - Live Events, H2H, Seasons & Leagues
    public func completeLiveEvent(_ event: LiveEvent, won: Bool, passingYards: Int, rushingYards: Int) {
        incrementAchievement("gp_yards_500", by: passingYards)
        if won {
            let isFirstWin = !completedLiveEventIds.contains(event.id)
            completedLiveEventIds.insert(event.id)
            let coins = isFirstWin ? event.firstWinCoins : event.repeatCoins
            awardRewards(coins: coins, xp: event.xpReward, collectibleId: event.rewardCollectibleId)
            incrementAchievement("daily_event", by: 1)
            if isFirstWin, let pid = event.rewardPackId, let items = openPack(pid, useCash: false, free: true) {
                pendingPackReveal = (SeedCatalogs.pack(pid).title, items)
            }
        } else {
            awardRewards(coins: 50, xp: 20)
        }
        saveToDatabase()
    }

    public func toggleGameplanPlay(_ playId: String) {
        if let idx = gameplanPlayIds.firstIndex(of: playId) {
            gameplanPlayIds.remove(at: idx)
        } else if gameplanPlayIds.count < 5 {
            gameplanPlayIds.append(playId)
        }
        saveToDatabase()
    }

    public func startH2HMatch(opponentName: String, teamAbbr: String, ovr: Int) -> H2HMatch {
        let randomCounters = Array(SeedCatalogs.plays.filter { $0.isCounterable }.shuffled().prefix(3).map { $0.id })
        let match = H2HMatch(
            id: UUID(),
            opponentId: UUID().uuidString,
            opponentName: opponentName,
            opponentTeamAbbr: teamAbbr,
            opponentOvr: ovr,
            opponentOffOvr: ovr + 1,
            opponentDefOvr: max(60, ovr - 1),
            opponentLevel: max(12, ovr - 55),
            opponentGameplanPlayIds: randomCounters,
            userScore: 0,
            opponentScore: 0,
            driveNumber: 1,
            isUserTurn: true,
            fanStakes: max(1_500, profile.teamOvr * 80),
            drives: [],
            status: "active"
        )
        h2hMatches.insert(match, at: 0)
        saveToDatabase()
        return match
    }

    public func completeH2HDrive(matchId: UUID, points: Int, plays: [PlayLogEntry]) {
        guard let idx = h2hMatches.firstIndex(where: { $0.id == matchId }) else { return }
        let userDrive = DriveRecord(id: UUID(), offenseName: profile.displayName, driveIndex: h2hMatches[idx].driveNumber, plays: plays, pointsScored: points)
        h2hMatches[idx].drives.append(userDrive)
        h2hMatches[idx].userScore += points
        h2hMatches[idx].driveNumber += 1

        let counterBonus = Double(gameplanPlayIds.count) * 0.06
        let oppScored = Double.random(in: 0...1) < max(0.18, 0.45 - counterBonus) ? ([3, 7, 8].randomElement() ?? 7) : 0
        let oppDrive = DriveRecord(id: UUID(), offenseName: h2hMatches[idx].opponentName, driveIndex: h2hMatches[idx].driveNumber, plays: [PlayLogEntry(playName: "Simulated Drive", yards: oppScored > 0 ? 68 : 14, wasCountered: oppScored == 0, summary: oppScored > 0 ? "Opponent scored \(oppScored)" : "Your Gameplan forced a stop!")], pointsScored: oppScored)
        h2hMatches[idx].drives.append(oppDrive)
        h2hMatches[idx].opponentScore += oppScored
        h2hMatches[idx].driveNumber += 1

        let prevDiv = profile.division
        if h2hMatches[idx].driveNumber > 6 {
            h2hMatches[idx].status = "completed"
            let won = h2hMatches[idx].userScore >= h2hMatches[idx].opponentScore
            let fanDelta = won ? h2hMatches[idx].fanStakes : -(h2hMatches[idx].fanStakes / 2)
            profile.fansTotal = max(0, profile.fansTotal + fanDelta)
            awardRewards(coins: won ? 2_500 : 500, xp: 120)
            if profile.division != prevDiv && profile.fansTotal > prevDiv.minFans {
                awardRewards(collectibleId: "col_h2h_master")
                showToast("Promoted to \(profile.division.rawValue)!", "Earned an H2H Master Collectible!")
            }
        }
        incrementAchievement("daily_drive", by: 1)
        incrementAchievement("h2h_hof", setExact: profile.fansTotal)
        saveToDatabase()
    }

    public func startNewSeason() {
        let nextNum = (seasonCampaign?.seasonNumber ?? 0) + 1
        let opponents = SeedTeamsAndPlayers.teams.filter { $0.abbr != profile.favoriteTeamAbbr }.shuffled()
        let games: [SeasonGame] = (1...16).map { week in
            let opp = opponents[(week - 1) % opponents.count]
            return SeasonGame(
                id: UUID(),
                weekNumber: week,
                roundLabel: "Week \(week)",
                opponentTeamAbbr: opp.abbr,
                isHome: week % 2 == 1,
                userScore: 0, cpuScore: 0,
                quarter: 1, clockSeconds: 90,
                ballYardline: 25, down: 1, yardsToGo: 10,
                userHasBall: true, playFilm: [], status: "pending"
            )
        }
        seasonCampaign = SeasonCampaign(
            seasonNumber: nextNum,
            userTeamAbbr: profile.favoriteTeamAbbr,
            currentWeek: 1,
            wins: 0, losses: 0,
            passingYards: 0, rushingYards: 0,
            status: "regular",
            games: games
        )
        saveToDatabase()
    }

    public func saveSeasonGameProgress(_ updatedGame: SeasonGame) {
        guard var camp = seasonCampaign,
              let idx = camp.games.firstIndex(where: { $0.id == updatedGame.id }) else { return }
        var saved = updatedGame
        saved.status = "in_progress"
        camp.games[idx] = saved
        seasonCampaign = camp
        saveToDatabase()
    }

    public func completeSeasonGame(_ finalGame: SeasonGame, passingYards: Int, rushingYards: Int) {
        guard var camp = seasonCampaign,
              let idx = camp.games.firstIndex(where: { $0.id == finalGame.id }) else { return }
        var g = finalGame
        g.status = "final"
        camp.games[idx] = g
        camp.passingYards += passingYards
        camp.rushingYards += rushingYards

        if g.userScore >= g.cpuScore {
            camp.wins += 1
            awardRewards(coins: 1_500, xp: 120)
        } else {
            camp.losses += 1
            awardRewards(coins: 450, xp: 50)
        }

        if let lg = league {
            league?.passingYardsProgress = lg.passingYardsProgress + passingYards
            league?.rushingYardsProgress = lg.rushingYardsProgress + rushingYards
            if g.userScore >= g.cpuScore {
                league?.seasonWinsProgress = lg.seasonWinsProgress + 1
            }
        }

        if camp.currentWeek == 16 {
            if camp.wins >= 8 {
                camp.status = "playoffs"
                camp.currentWeek = 17
                let opp = SeedTeamsAndPlayers.teams.filter { $0.abbr != camp.userTeamAbbr }.randomElement()!
                camp.games.append(SeasonGame(id: UUID(), weekNumber: 17, roundLabel: "Divisional Playoff", opponentTeamAbbr: opp.abbr, isHome: true, userScore: 0, cpuScore: 0, quarter: 1, clockSeconds: 90, ballYardline: 25, down: 1, yardsToGo: 10, userHasBall: true, playFilm: [], status: "pending"))
            } else {
                camp.status = "eliminated"
            }
        } else if camp.currentWeek == 17 {
            if g.userScore >= g.cpuScore {
                camp.status = "super_bowl"
                camp.currentWeek = 20
                let opp = SeedTeamsAndPlayers.teams.filter { $0.abbr != camp.userTeamAbbr }.randomElement()!
                camp.games.append(SeasonGame(id: UUID(), weekNumber: 20, roundLabel: "Super Bowl", opponentTeamAbbr: opp.abbr, isHome: true, userScore: 0, cpuScore: 0, quarter: 1, clockSeconds: 90, ballYardline: 25, down: 1, yardsToGo: 10, userHasBall: true, playFilm: [], status: "pending"))
            } else {
                camp.status = "eliminated"
            }
        } else if camp.currentWeek == 20 {
            camp.status = "completed"
            if g.userScore >= g.cpuScore {
                awardRewards(coins: 15_000, cash: 100, xp: 500, collectibleId: "col_season_master")
                incrementAchievement("season_sb", by: 1)
                showToast("Super Bowl Champions!", "Earned a Season Master Collectible!")
            }
        } else {
            camp.currentWeek += 1
        }

        seasonCampaign = camp
        saveToDatabase()
    }

    // MARK: - Leagues & LvL
    public func createOrJoinLeague(name: String) {
        let userMember = LeagueMember(id: currentUserId, displayName: profile.displayName, teamAbbr: profile.favoriteTeamAbbr, ovr: profile.teamOvr, offOvr: profile.offenseOvr, defOvr: profile.defenseOvr, level: profile.level, fans: profile.fansTotal, role: "commissioner")
        let bots = [
            LeagueMember(id: "m1", displayName: "Squadsnipers", teamAbbr: "LV", ovr: 92, offOvr: 93, defOvr: 92, level: 46, fans: 450_000, role: "admin"),
            LeagueMember(id: "m2", displayName: "SeahawkSpeed", teamAbbr: "SEA", ovr: 95, offOvr: 95, defOvr: 95, level: 29, fans: 210_000, role: "member"),
            LeagueMember(id: "m3", displayName: "MiracleMan", teamAbbr: "NYG", ovr: 96, offOvr: 99, defOvr: 95, level: 34, fans: 125_000, role: "member")
        ]
        league = LeagueState(
            id: UUID(),
            name: name.isEmpty ? "Gridiron Legends" : name,
            minOvr: 65,
            members: [userMember] + bots,
            chat: [
                LeagueChatMessage(id: UUID(), senderName: "System", body: "Welcome to \(name.isEmpty ? "Gridiron Legends" : name)! Spin an LvL tournament anytime.", sentAt: Date(), isSystem: true),
                LeagueChatMessage(id: UUID(), senderName: "Squadsnipers", body: "Let's grind passing yards for 99 Jerry Rice!", sentAt: Date(), isSystem: false)
            ],
            activeTournament: nil,
            passingYardsProgress: 4_200,
            rushingYardsProgress: 2_800,
            seasonWinsProgress: 12
        )
        saveToDatabase()
    }

    public func sendLeagueChat(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, league != nil else { return }
        league?.chat.append(LeagueChatMessage(id: UUID(), senderName: profile.displayName, body: trimmed, sentAt: Date(), isSystem: false))
        saveToDatabase()
    }

    public func spinLvLTournament(type: String = "lvl") {
        guard league != nil else { return }
        league?.activeTournament = LeagueTournament(
            id: UUID(),
            type: type,
            rivalLeagueName: type == "lvl" ? "CHS Elite" : "Internal Bracket",
            userLeagueScore: 16,
            rivalLeagueScore: 14,
            userDrivesRemaining: 3,
            status: "active"
        )
        league?.chat.append(LeagueChatMessage(id: UUID(), senderName: "System", body: "Tournament started! Play your 3 drives.", sentAt: Date(), isSystem: true))
        saveToDatabase()
    }

    public func completeLvLDrive(points: Int) {
        guard var t = league?.activeTournament, t.userDrivesRemaining > 0 else { return }
        t.userLeagueScore += points
        t.userDrivesRemaining -= 1
        if t.userDrivesRemaining == 0 {
            t.status = "finished"
            let won = t.userLeagueScore >= t.rivalLeagueScore
            awardRewards(coins: won ? 5_000 : 1_500, xp: 200, collectibleId: won ? "trophy_gold" : "trophy_silver")
        }
        league?.activeTournament = t
        saveToDatabase()
    }

    // MARK: - Inbox & Trophy Room
    public func claimAllInbox() {
        var totalCoins = 0
        var totalCash = 0
        for i in inbox.indices where !inbox[i].isClaimed && !inbox[i].isNewsOnly {
            inbox[i].isClaimed = true
            totalCoins += inbox[i].coins
            totalCash += inbox[i].cash
            if let pid = inbox[i].playerTemplateId {
                playerInstances.append(PlayerInstance(templateId: pid, status: .bench))
            }
        }
        awardRewards(coins: totalCoins, cash: totalCash)
        if totalCoins > 0 || totalCash > 0 {
            showToast("Inbox Claimed", "Collected \(totalCoins.formatted()) Coins and \(totalCash) Cash.")
        }
    }

    public func claimAchievement(_ id: String) {
        guard let idx = achievements.firstIndex(where: { $0.id == id }),
              !achievements[idx].isClaimed,
              achievements[idx].currentValue >= achievements[idx].targetValue else { return }
        achievements[idx].isClaimed = true
        awardRewards(
            coins: achievements[idx].rewardCoins,
            cash: achievements[idx].rewardCash,
            xp: 100,
            playerTemplateId: achievements[idx].rewardPlayerTemplateId
        )
        showToast("Achievement Claimed", achievements[idx].title)
    }

    private func incrementAchievement(_ id: String, by amount: Int = 0, setExact: Int? = nil) {
        guard let idx = achievements.firstIndex(where: { $0.id == id }) else { return }
        if let exact = setExact {
            achievements[idx].currentValue = max(achievements[idx].currentValue, exact)
        } else {
            achievements[idx].currentValue += amount
        }
    }

    public func showToast(_ title: String, _ body: String, isWarning: Bool = false) {
        toastMessage = (title, body, isWarning)
    }

    private func startRegenTimer() {
        regenTimer?.invalidate()
        regenTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshStaminaFromClock()
            }
        }
    }

    private func seedInitialMarketplaceAndInbox() {
        inbox = [
            InboxItem(id: UUID(), title: "Welcome to Gridiron 16!", body: "Claim your kickoff Coins and Cash to rip Pro Packs or bid on the Auction House.", coins: 5_000, cash: 100, packId: nil, playerTemplateId: nil, isClaimed: false, isNewsOnly: false, createdAt: Date()),
            InboxItem(id: UUID(), title: "All-Era Rosters Active", body: "Today's 2025–26 stars, 2015–16 classics, and Retro Legends are live in Packs and the Auction House.", coins: 0, cash: 0, packId: nil, playerTemplateId: nil, isClaimed: true, isNewsOnly: true, createdAt: Date())
        ]
        refreshBotAuctionMarket()
    }

    public func saveToDatabase() {
        let slotIds = Dictionary(uniqueKeysWithValues: lineupSlots.map { ($0.key.rawValue, $0.value.id) })
        let snap = SaveSnapshot(
            profile: profile,
            playerInstances: playerInstances,
            lineupSlotIds: slotIds,
            collectibles: collectibles,
            setProgress: setProgress,
            completedLiveEventIds: Array(completedLiveEventIds),
            auctionListings: auctionListings,
            gameplanPlayIds: gameplanPlayIds,
            h2hMatches: h2hMatches,
            seasonCampaign: seasonCampaign,
            league: league,
            inbox: inbox,
            achievements: achievements
        )
        if let data = try? JSONEncoder().encode(snap) {
            sqlite.saveBlob(key: snapshotKey, data: data)
        }
    }

    private func loadFromDatabase() -> Bool {
        guard let data = sqlite.loadBlob(key: snapshotKey),
              let snap = try? JSONDecoder().decode(SaveSnapshot.self, from: data) else {
            return false
        }
        profile = snap.profile
        playerInstances = snap.playerInstances
        let byId = Dictionary(uniqueKeysWithValues: playerInstances.map { ($0.id, $0) })
        var restoredSlots: [LineupSlotKey: PlayerInstance] = [:]
        for (k, uid) in snap.lineupSlotIds {
            if let slotKey = LineupSlotKey(rawValue: k), let inst = byId[uid] {
                restoredSlots[slotKey] = inst
            }
        }
        lineupSlots = restoredSlots
        collectibles = snap.collectibles
        setProgress = snap.setProgress
        completedLiveEventIds = Set(snap.completedLiveEventIds)
        auctionListings = snap.auctionListings
        gameplanPlayIds = snap.gameplanPlayIds
        h2hMatches = snap.h2hMatches
        seasonCampaign = snap.seasonCampaign
        league = snap.league
        inbox = snap.inbox
        achievements = snap.achievements
        recomputeTeamOvr()
        return true
    }
}
