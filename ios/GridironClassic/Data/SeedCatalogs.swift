import Foundation

public enum SeedCatalogs {
    public static let collectibles: [CollectibleTemplate] = [
        CollectibleTemplate(id: "trophy_bronze", title: "Bronze Trophy", description: "Trade in Sets for Silver Trophies or Player Packs.", category: .trophy, tier: .bronze, programName: "Core", isAuctionable: true, quicksellCoins: 100),
        CollectibleTemplate(id: "trophy_silver", title: "Silver Trophy", description: "Trade 5 Silver Trophies for a Gold Trophy.", category: .trophy, tier: .silver, programName: "Core", isAuctionable: true, quicksellCoins: 350),
        CollectibleTemplate(id: "trophy_gold", title: "Gold Trophy", description: "Used in Team Sets, Flashbacks, and Elite Upgrades.", category: .trophy, tier: .gold, programName: "Core", isAuctionable: true, quicksellCoins: 1_500),
        CollectibleTemplate(id: "trophy_elite", title: "Elite Trophy", description: "Premier Set currency for Legends and Masters.", category: .trophy, tier: .elite, programName: "Core", isAuctionable: true, quicksellCoins: 6_500),
        CollectibleTemplate(id: "col_domination", title: "Domination Collectible", description: "Earned from NFL Domination Live Events toward 99 OVR Gronkowski.", category: .domination, tier: .elite, programName: "Domination", isAuctionable: false, quicksellCoins: 250),
        CollectibleTemplate(id: "col_freeze", title: "Frozen Collectible", description: "Seasonal Ultimate Freeze token for 99 OVR Bo Jackson.", category: .promo, tier: .gold, programName: "Ultimate Freeze", isAuctionable: true, quicksellCoins: 500),
        CollectibleTemplate(id: "col_h2h_master", title: "H2H Master Collectible", description: "Earned by climbing Head-to-Head Divisions toward Mobile Master OBJ.", category: .h2hCollectible, tier: .master, programName: "Mobile Master", isAuctionable: false, quicksellCoins: 0),
        CollectibleTemplate(id: "col_season_master", title: "Season Master Collectible", description: "Earned by winning a 16-game Season Super Bowl.", category: .seasonCollectible, tier: .master, programName: "Mobile Master", isAuctionable: false, quicksellCoins: 0),
        CollectibleTemplate(id: "col_qs_10k", title: "10,000 Coin Quicksell", description: "Redeem immediately for 10,000 Coins.", category: .quicksell, tier: .gold, programName: "Live Events", isAuctionable: false, quicksellCoins: 10_000)
    ]

    public static func collectible(_ id: String) -> CollectibleTemplate {
        collectibles.first(where: { $0.id == id }) ?? collectibles[0]
    }

    public static let packs: [PackDefinition] = [
        PackDefinition(id: "pack_starter", title: "Welcome Pack", subtitle: "2 Gold Players + 3 Silver Players", category: "Featured", ribbonTag: nil, costCoins: nil, costCash: nil, cardCount: 5, guaranteedElite: false, guaranteedGoldCount: 2, trophyCount: 0, eraFilter: nil),
        PackDefinition(id: "pack_pro", title: "Pro Pack", subtitle: "The fan-favorite pack: 1 Gold or better, 2 Silver, 2 Bronze + Trophy.", category: "Player Packs", ribbonTag: "#1 ITEM", costCoins: 7_500, costCash: 150, cardCount: 5, guaranteedElite: false, guaranteedGoldCount: 1, trophyCount: 1, eraFilter: nil),
        PackDefinition(id: "pack_all_pro", title: "All-Pro Pack", subtitle: "Contains 1 Guaranteed Elite, 3 Gold or better players, and 2 Trophies.", category: "Player Packs", ribbonTag: "NEW", costCoins: 35_000, costCash: 400, cardCount: 6, guaranteedElite: true, guaranteedGoldCount: 3, trophyCount: 2, eraFilter: nil),
        PackDefinition(id: "pack_legends", title: "All-Era Legends Pack", subtitle: "2 Elites (2015–16, Retro, or 2025–26 Stars) + 3 Gold players.", category: "Featured", ribbonTag: "NEW", costCoins: 65_000, costCash: 700, cardCount: 6, guaranteedElite: true, guaranteedGoldCount: 3, trophyCount: 1, eraFilter: .retroLegend),
        PackDefinition(id: "pack_freeze", title: "Ultimate Freeze Pack", subtitle: "Themed Winter Stars + Frozen Collectibles toward 99 OVR Bo Jackson.", category: "Featured", ribbonTag: "NEW", costCoins: 50_000, costCash: 550, cardCount: 5, guaranteedElite: true, guaranteedGoldCount: 2, trophyCount: 1, eraFilter: .themedProgram),
        PackDefinition(id: "pack_pro_bundle", title: "10x Pro Pack Bundle", subtitle: "10 Pro Packs plus an Elite Bundle Topper.", category: "Bundles", ribbonTag: "NEW", costCoins: nil, costCash: 1_200, cardCount: 10, guaranteedElite: true, guaranteedGoldCount: 5, trophyCount: 3, eraFilter: nil)
    ]

    public static func pack(_ id: String) -> PackDefinition {
        packs.first(where: { $0.id == id }) ?? packs[1]
    }

    public static let sets: [SetDefinition] = [
        SetDefinition(
            id: "set_trophy_silver",
            category: .upgrades,
            title: "Bronze Trophy Upgrade",
            description: "Add 5 Bronze Trophies for a Silver Trophy & 1,500 Coins.",
            requirements: (1...5).map { SetRequirement(slotIndex: $0, label: "Bronze Trophy", kind: "collectible", requiredTier: .bronze, requiredCategory: .trophy, requiredTemplateId: "trophy_bronze") },
            rewardPlayerTemplateId: nil,
            rewardPackId: nil,
            rewardCoins: 1_500,
            isRepeatable: true
        ),
        SetDefinition(
            id: "set_gold_upgrade",
            category: .recommended,
            title: "Silver Player Exchange",
            description: "Collect 3 Silver Players & 2 Gold Trophies for an All-Pro Pack.",
            requirements: [
                SetRequirement(slotIndex: 1, label: "Silver Player", kind: "player", requiredTier: .silver, requiredCategory: nil, requiredTemplateId: nil),
                SetRequirement(slotIndex: 2, label: "Silver Player", kind: "player", requiredTier: .silver, requiredCategory: nil, requiredTemplateId: nil),
                SetRequirement(slotIndex: 3, label: "Silver Player", kind: "player", requiredTier: .silver, requiredCategory: nil, requiredTemplateId: nil),
                SetRequirement(slotIndex: 4, label: "Gold Trophy", kind: "collectible", requiredTier: .gold, requiredCategory: .trophy, requiredTemplateId: "trophy_gold"),
                SetRequirement(slotIndex: 5, label: "Gold Trophy", kind: "collectible", requiredTier: .gold, requiredCategory: .trophy, requiredTemplateId: "trophy_gold")
            ],
            rewardPlayerTemplateId: nil,
            rewardPackId: "pack_all_pro",
            rewardCoins: 2_500,
            isRepeatable: true
        ),
        SetDefinition(
            id: "set_domination_gronk",
            category: .events,
            title: "Domination 99 Gronkowski",
            description: "Complete 4 Domination Collectibles to unlock 99 OVR Domination Gronk (+5 STR).",
            requirements: (1...4).map { SetRequirement(slotIndex: $0, label: "Domination", kind: "collectible", requiredTier: .elite, requiredCategory: .domination, requiredTemplateId: "col_domination") },
            rewardPlayerTemplateId: "dom_gronk_99",
            rewardPackId: nil,
            rewardCoins: 25_000,
            isRepeatable: false
        ),
        SetDefinition(
            id: "set_freeze_bo",
            category: .seasonal,
            title: "Ultimate Freeze 99 Bo Jackson",
            description: "Slot 2 Elite Trophies + 2 Frozen Collectibles for 99 OVR Bo Jackson (+2 SPD).",
            requirements: [
                SetRequirement(slotIndex: 1, label: "Elite Trophy", kind: "collectible", requiredTier: .elite, requiredCategory: .trophy, requiredTemplateId: "trophy_elite"),
                SetRequirement(slotIndex: 2, label: "Elite Trophy", kind: "collectible", requiredTier: .elite, requiredCategory: .trophy, requiredTemplateId: "trophy_elite"),
                SetRequirement(slotIndex: 3, label: "Frozen Token", kind: "collectible", requiredTier: .gold, requiredCategory: .promo, requiredTemplateId: "col_freeze"),
                SetRequirement(slotIndex: 4, label: "Frozen Token", kind: "collectible", requiredTier: .gold, requiredCategory: .promo, requiredTemplateId: "col_freeze")
            ],
            rewardPlayerTemplateId: "uf_bo_99",
            rewardPackId: nil,
            rewardCoins: 20_000,
            isRepeatable: false
        ),
        SetDefinition(
            id: "set_mm_obj",
            category: .players,
            title: "Mobile Master 99 Odell Beckham",
            description: "Combine H2H Master, Season Master & 2 Elite Trophies for 99 OVR OBJ (+5 AWR).",
            requirements: [
                SetRequirement(slotIndex: 1, label: "H2H Master", kind: "collectible", requiredTier: .master, requiredCategory: .h2hCollectible, requiredTemplateId: "col_h2h_master"),
                SetRequirement(slotIndex: 2, label: "Season Master", kind: "collectible", requiredTier: .master, requiredCategory: .seasonCollectible, requiredTemplateId: "col_season_master"),
                SetRequirement(slotIndex: 3, label: "Elite Trophy", kind: "collectible", requiredTier: .elite, requiredCategory: .trophy, requiredTemplateId: "trophy_elite"),
                SetRequirement(slotIndex: 4, label: "Elite Trophy", kind: "collectible", requiredTier: .elite, requiredCategory: .trophy, requiredTemplateId: "trophy_elite")
            ],
            rewardPlayerTemplateId: "mm_obj_99",
            rewardPackId: nil,
            rewardCoins: 50_000,
            isRepeatable: false
        ),
        SetDefinition(
            id: "set_legends_moss",
            category: .players,
            title: "Ultimate Legend 99 Randy Moss",
            description: "Trade 2 Gold Players + 2 Elite Trophies for 99 OVR Ultimate Legend Randy Moss.",
            requirements: [
                SetRequirement(slotIndex: 1, label: "Gold Player", kind: "player", requiredTier: .gold, requiredCategory: nil, requiredTemplateId: nil),
                SetRequirement(slotIndex: 2, label: "Gold Player", kind: "player", requiredTier: .gold, requiredCategory: nil, requiredTemplateId: nil),
                SetRequirement(slotIndex: 3, label: "Elite Trophy", kind: "collectible", requiredTier: .elite, requiredCategory: .trophy, requiredTemplateId: "trophy_elite"),
                SetRequirement(slotIndex: 4, label: "Elite Trophy", kind: "collectible", requiredTier: .elite, requiredCategory: .trophy, requiredTemplateId: "trophy_elite")
            ],
            rewardPlayerTemplateId: "ul_moss_99",
            rewardPackId: nil,
            rewardCoins: 15_000,
            isRepeatable: true
        )
    ]

    public static let liveEvents: [LiveEvent] = [
        LiveEvent(
            id: "ev_tutorial", title: "Training Camp Drill", programName: "Onboarding",
            description: "Complete 2 passes downfield to learn touch passing & ball-carrier skill moves.",
            mapX: 50, mapY: 50, staminaCost: 0, minLevel: 1, starRating: 1.0, isRepeatable: false,
            challengeType: .passingDrill, difficulty: "Rookie", cpuTeamAbbr: "DAL",
            firstWinCoins: 2_500, repeatCoins: 250, xpReward: 150,
            rewardCollectibleId: "trophy_bronze", rewardPackId: nil, expiresMinutesFromNow: 9999, isTutorial: true
        ),
        LiveEvent(
            id: "ev_daily_warmup", title: "Daily Warm-Up", programName: "Daily Warm-Up",
            description: "Gain 30 rushing yards in 4 attempts. Grants a Pro Pack on first win!",
            mapX: 73, mapY: 66, staminaCost: 3, minLevel: 1, starRating: 2.5, isRepeatable: true,
            challengeType: .rushingDrill, difficulty: "Pro", cpuTeamAbbr: "MIA",
            firstWinCoins: 1_200, repeatCoins: 300, xpReward: 90,
            rewardCollectibleId: "trophy_silver", rewardPackId: "pack_pro", expiresMinutesFromNow: 420, isTutorial: false
        ),
        LiveEvent(
            id: "ev_scrimmage", title: "Oklahoma Scrimmage", programName: "Scrimmage",
            description: "Beat the linebacker 1-on-1 into the end zone.",
            mapX: 55, mapY: 62, staminaCost: 2, minLevel: 1, starRating: 2.0, isRepeatable: true,
            challengeType: .oklahoma, difficulty: "Rookie", cpuTeamAbbr: "KC",
            firstWinCoins: 750, repeatCoins: 200, xpReward: 65,
            rewardCollectibleId: "trophy_bronze", rewardPackId: nil, expiresMinutesFromNow: 95, isTutorial: false
        ),
        LiveEvent(
            id: "ev_freeze", title: "Ultimate Freeze Blitz", programName: "Ultimate Freeze",
            description: "Complete 2 passes downfield for a Frozen Collectible & Gold Trophy.",
            mapX: 43, mapY: 26, staminaCost: 5, minLevel: 1, starRating: 3.5, isRepeatable: true,
            challengeType: .passingDrill, difficulty: "All-Pro", cpuTeamAbbr: "GB",
            firstWinCoins: 1_800, repeatCoins: 450, xpReward: 150,
            rewardCollectibleId: "col_freeze", rewardPackId: nil, expiresMinutesFromNow: 290, isTutorial: false
        ),
        LiveEvent(
            id: "ev_clutch_fg", title: "Clutch Kicking Clinic", programName: "Special Teams",
            description: "Swipe the kicking wedge to drill a 45-yard Field Goal.",
            mapX: 79, mapY: 34, staminaCost: 4, minLevel: 1, starRating: 3.0, isRepeatable: true,
            challengeType: .fgDrill, difficulty: "Pro", cpuTeamAbbr: "NE",
            firstWinCoins: 1_500, repeatCoins: 350, xpReward: 110,
            rewardCollectibleId: "col_qs_10k", rewardPackId: nil, expiresMinutesFromNow: 210, isTutorial: false
        ),
        LiveEvent(
            id: "ev_domination", title: "NFL Domination", programName: "Domination",
            description: "4th Quarter Comeback! Score a touchdown from the 35-yard line to earn a Domination Collectible.",
            mapX: 20, mapY: 56, staminaCost: 10, minLevel: 3, starRating: 4.5, isRepeatable: true,
            challengeType: .comeback, difficulty: "All-Madden", cpuTeamAbbr: "ARI",
            firstWinCoins: 2_000, repeatCoins: 600, xpReward: 240,
            rewardCollectibleId: "col_domination", rewardPackId: nil, expiresMinutesFromNow: 185, isTutorial: false
        )
    ]

    public static let plays: [PlayDefinition] = [
        // RUN
        PlayDefinition(id: "play_fb_dive", unit: .offense, formation: "I Form Pro", name: "FB Dive", category: .run, isCounterable: true, isSuggested: true, primaryTargetLabel: "HB", routes: [
            "HB": [RoutePoint(dx: 0, dy: 2), RoutePoint(dx: 0.5, dy: 12)],
            "WR1": [RoutePoint(dx: 0, dy: 10)], "WR2": [RoutePoint(dx: 0, dy: 10)]
        ]),
        PlayDefinition(id: "play_hb_toss", unit: .offense, formation: "Strong I", name: "HB Toss", category: .run, isCounterable: true, isSuggested: false, primaryTargetLabel: "HB", routes: [
            "HB": [RoutePoint(dx: 8, dy: 1), RoutePoint(dx: 12, dy: 16)],
            "WR1": [RoutePoint(dx: -2, dy: 8)], "TE": [RoutePoint(dx: 4, dy: 6)]
        ]),
        PlayDefinition(id: "play_hb_counter", unit: .offense, formation: "Singleback Ace", name: "HB Counter", category: .run, isCounterable: true, isSuggested: false, primaryTargetLabel: "HB", routes: [
            "HB": [RoutePoint(dx: -3, dy: 0), RoutePoint(dx: 5, dy: 14)],
            "WR1": [RoutePoint(dx: 0, dy: 12)], "WR2": [RoutePoint(dx: 0, dy: 12)]
        ]),
        // SHORT PASS
        PlayDefinition(id: "play_double_slants", unit: .offense, formation: "Shotgun Spread", name: "Double Slants", category: .shortPass, isCounterable: true, isSuggested: true, primaryTargetLabel: "WR1", routes: [
            "WR1": [RoutePoint(dx: 0, dy: 4), RoutePoint(dx: 11, dy: 12)],
            "WR2": [RoutePoint(dx: 0, dy: 4), RoutePoint(dx: -11, dy: 12)],
            "TE": [RoutePoint(dx: 0, dy: 8), RoutePoint(dx: 6, dy: 8)],
            "HB": [RoutePoint(dx: -6, dy: 2), RoutePoint(dx: -10, dy: 6)]
        ]),
        PlayDefinition(id: "play_stick", unit: .offense, formation: "Shotgun Trips", name: "TE Stick", category: .shortPass, isCounterable: true, isSuggested: false, primaryTargetLabel: "TE", routes: [
            "TE": [RoutePoint(dx: 0, dy: 7), RoutePoint(dx: 3, dy: 7)],
            "WR1": [RoutePoint(dx: 0, dy: 16)], "WR2": [RoutePoint(dx: 6, dy: 4)], "HB": [RoutePoint(dx: -5, dy: 3)]
        ]),
        PlayDefinition(id: "play_slot_in_drag", unit: .offense, formation: "Singleback Bunch", name: "Slot In Drag", category: .shortPass, isCounterable: true, isSuggested: false, primaryTargetLabel: "WR2", routes: [
            "WR1": [RoutePoint(dx: 0, dy: 3), RoutePoint(dx: 15, dy: 5)],
            "WR2": [RoutePoint(dx: 0, dy: 9), RoutePoint(dx: -12, dy: 10)],
            "TE": [RoutePoint(dx: 0, dy: 12), RoutePoint(dx: 8, dy: 18)], "HB": [RoutePoint(dx: 5, dy: 5)]
        ]),
        // LONG PASS
        PlayDefinition(id: "play_seam_678", unit: .offense, formation: "Shotgun Spread", name: "Seam 678", category: .longPass, isCounterable: true, isSuggested: true, primaryTargetLabel: "TE", routes: [
            "WR1": [RoutePoint(dx: 0, dy: 12), RoutePoint(dx: 6, dy: 24)],
            "WR2": [RoutePoint(dx: 0, dy: 26)],
            "TE": [RoutePoint(dx: -1, dy: 14), RoutePoint(dx: 6, dy: 24)],
            "HB": [RoutePoint(dx: 5, dy: 4)]
        ]),
        PlayDefinition(id: "play_hail_mary", unit: .offense, formation: "Shotgun Spread", name: "Hail Mary", category: .longPass, isCounterable: true, isSuggested: false, primaryTargetLabel: "WR1", routes: [
            "WR1": [RoutePoint(dx: 0, dy: 32)], "WR2": [RoutePoint(dx: 0, dy: 32)],
            "TE": [RoutePoint(dx: -2, dy: 28)], "HB": [RoutePoint(dx: 4, dy: 8)]
        ]),
        PlayDefinition(id: "play_te_corner", unit: .offense, formation: "Singleback Ace", name: "TE Corner", category: .longPass, isCounterable: true, isSuggested: false, primaryTargetLabel: "TE", routes: [
            "WR1": [RoutePoint(dx: 0, dy: 12), RoutePoint(dx: -8, dy: 22)],
            "WR2": [RoutePoint(dx: 0, dy: 14)],
            "TE": [RoutePoint(dx: 0, dy: 10), RoutePoint(dx: 10, dy: 20)], "HB": [RoutePoint(dx: -4, dy: 3)]
        ]),
        // PLAY ACTION
        PlayDefinition(id: "play_pa_crossers", unit: .offense, formation: "Singleback Ace", name: "PA Crossers", category: .playAction, isCounterable: true, isSuggested: true, primaryTargetLabel: "WR1", routes: [
            "WR1": [RoutePoint(dx: 0, dy: 8), RoutePoint(dx: 16, dy: 20)],
            "WR2": [RoutePoint(dx: 0, dy: 16)],
            "TE": [RoutePoint(dx: 0, dy: 6), RoutePoint(dx: -14, dy: 12)], "HB": [RoutePoint(dx: 1, dy: 3)]
        ]),
        PlayDefinition(id: "play_pa_te_drag", unit: .offense, formation: "I Form Pro", name: "PA TE Drag", category: .playAction, isCounterable: true, isSuggested: false, primaryTargetLabel: "TE", routes: [
            "TE": [RoutePoint(dx: 0, dy: 5), RoutePoint(dx: -14, dy: 10)],
            "WR1": [RoutePoint(dx: 0, dy: 22)], "WR2": [RoutePoint(dx: 0, dy: 10), RoutePoint(dx: 10, dy: 15)], "HB": [RoutePoint(dx: 5, dy: 2)]
        ]),
        // SPECIAL TEAMS
        PlayDefinition(id: "play_fg", unit: .specialTeams, formation: "Field Goal", name: "Field Goal", category: .specialTeams, isCounterable: false, isSuggested: true, primaryTargetLabel: "K", routes: [:]),
        PlayDefinition(id: "play_punt", unit: .specialTeams, formation: "Punt", name: "Punt", category: .specialTeams, isCounterable: false, isSuggested: false, primaryTargetLabel: "P", routes: [:]),
        // DEFENSE
        PlayDefinition(id: "def_cover2", unit: .defense, formation: "Nickel", name: "Cover 2 Zone", category: .defense, isCounterable: false, isSuggested: true, primaryTargetLabel: "MLB", routes: [:]),
        PlayDefinition(id: "def_cover3", unit: .defense, formation: "3-4 Odd", name: "Cover 3 Sky", category: .defense, isCounterable: false, isSuggested: false, primaryTargetLabel: "S", routes: [:]),
        PlayDefinition(id: "def_pinch_buck", unit: .defense, formation: "3-4 Odd", name: "Pinch Buck 0", category: .defense, isCounterable: false, isSuggested: false, primaryTargetLabel: "OLB", routes: [:])
    ]

    public static func play(_ id: String) -> PlayDefinition {
        plays.first(where: { $0.id == id }) ?? plays[0]
    }

    public static let achievements: [AchievementGoal] = [
        AchievementGoal(id: "daily_event", category: "Daily", title: "Daily Warmup", description: "Win 1 Live Event today.", targetValue: 1, currentValue: 0, rewardCoins: 1_000, rewardCash: 25, rewardPlayerTemplateId: nil, isClaimed: false),
        AchievementGoal(id: "daily_pack", category: "Daily", title: "Pack Ripper", description: "Open 1 Pack from the Store.", targetValue: 1, currentValue: 0, rewardCoins: 750, rewardCash: 25, rewardPlayerTemplateId: nil, isClaimed: false),
        AchievementGoal(id: "daily_drive", category: "Daily", title: "Drive Finisher", description: "Complete 1 H2H or Season drive.", targetValue: 1, currentValue: 0, rewardCoins: 1_250, rewardCash: 50, rewardPlayerTemplateId: nil, isClaimed: false),
        AchievementGoal(id: "gp_yards_500", category: "Gameplay", title: "Air Raid", description: "Throw for 500 total passing yards.", targetValue: 500, currentValue: 0, rewardCoins: 5_000, rewardCash: 100, rewardPlayerTemplateId: nil, isClaimed: false),
        AchievementGoal(id: "h2h_hof", category: "H2H", title: "Road to Hall of Fame", description: "Reach 100,000 Fans in Head-to-Head.", targetValue: 100_000, currentValue: 0, rewardCoins: 15_000, rewardCash: 250, rewardPlayerTemplateId: "cur_lamar_96", isClaimed: false),
        AchievementGoal(id: "season_sb", category: "Seasons", title: "Lombardi Hardware", description: "Win a 16-game Season Super Bowl.", targetValue: 1, currentValue: 0, rewardCoins: 25_000, rewardCash: 300, rewardPlayerTemplateId: nil, isClaimed: false),
        AchievementGoal(id: "master_sets_3", category: "Master", title: "Mobile Master Sets", description: "Complete 3 Sets across any category.", targetValue: 3, currentValue: 0, rewardCoins: 20_000, rewardCash: 500, rewardPlayerTemplateId: "mm_obj_99", isClaimed: false)
    ]
}
