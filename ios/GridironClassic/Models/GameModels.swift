import Foundation

// MARK: - Core Enums

public enum Conference: String, Codable, CaseIterable, Sendable {
    case AFC, NFC
}

public enum NFLDivision: String, Codable, CaseIterable, Sendable {
    case north = "North"
    case south = "South"
    case east = "East"
    case west = "West"
}

public enum PlayerPosition: String, Codable, CaseIterable, Sendable {
    case QB, HB, FB, WR, TE, OT, OG, C
    case DE, DT, OLB, MLB, CB, S
    case K, P, KR, PR

    public var unit: LineupUnit {
        switch self {
        case .QB, .HB, .FB, .WR, .TE, .OT, .OG, .C: return .offense
        case .DE, .DT, .OLB, .MLB, .CB, .S: return .defense
        case .K, .P, .KR, .PR: return .specialTeams
        }
    }
}

public enum LineupUnit: String, Codable, CaseIterable, Sendable {
    case offense = "Offense"
    case defense = "Defense"
    case specialTeams = "Special"
}

public enum LineupSlotKey: String, Codable, CaseIterable, Sendable {
    // 12 Offense
    case QB, HB, FB_FLEX, WR1, WR2, TE, WR_TE_FLEX, OT1, OT2, OG1, OG2, C
    // 14 Defense
    case DE1, DE2, DT1, DT2, OLB1, OLB2, MLB1, MLB_FLEX, CB1, CB2, NICKEL, DIME, FS, SS
    // 4 Special Teams
    case K, P, KR, PR

    public var unit: LineupUnit {
        switch self {
        case .QB, .HB, .FB_FLEX, .WR1, .WR2, .TE, .WR_TE_FLEX, .OT1, .OT2, .OG1, .OG2, .C:
            return .offense
        case .DE1, .DE2, .DT1, .DT2, .OLB1, .OLB2, .MLB1, .MLB_FLEX, .CB1, .CB2, .NICKEL, .DIME, .FS, .SS:
            return .defense
        case .K, .P, .KR, .PR:
            return .specialTeams
        }
    }

    public var displayLabel: String {
        switch self {
        case .FB_FLEX: return "HB/FB"
        case .WR_TE_FLEX: return "FLEX"
        case .MLB_FLEX: return "3-4 LB"
        default: return rawValue
        }
    }

    public func accepts(_ position: PlayerPosition) -> Bool {
        switch self {
        case .QB: return position == .QB
        case .HB: return position == .HB
        case .FB_FLEX: return position == .HB || position == .FB
        case .WR1, .WR2: return position == .WR
        case .TE: return position == .TE
        case .WR_TE_FLEX: return position == .WR || position == .TE
        case .OT1, .OT2: return position == .OT
        case .OG1, .OG2: return position == .OG
        case .C: return position == .C
        case .DE1, .DE2: return position == .DE
        case .DT1, .DT2: return position == .DT
        case .OLB1, .OLB2: return position == .OLB
        case .MLB1, .MLB_FLEX: return position == .MLB || position == .OLB
        case .CB1, .CB2, .NICKEL, .DIME: return position == .CB
        case .FS, .SS: return position == .S
        case .K: return position == .K
        case .P: return position == .P
        case .KR: return position == .KR || position == .WR || position == .HB
        case .PR: return position == .PR || position == .WR || position == .CB
        }
    }
}

public enum PlayerEra: String, Codable, CaseIterable, Sendable {
    case current2026 = "2025-26 Current"
    case classic2015 = "2015-16 Classic"
    case retroLegend = "Retro Legend"
    case themedProgram = "Themed Program"
}

public enum BoostScope: String, Codable, Sendable {
    case none, selfOnly, position, team
}

public enum StatKey: String, Codable, CaseIterable, Sendable {
    case SPD, STR, AGI, ACC, AWR, CAT, CIT, RTE
    case THP, THA, TAS, TAM, TAD
    case TRK, ELU, BCV, PBK, RBK
    case TAK, HTP, PWM, FNM, BSH, MCV, ZCV, PRS
    case KPW, KAC
}

public struct PlayerStats: Codable, Hashable, Sendable {
    public var values: [String: Int]

    public init(_ values: [StatKey: Int]) {
        var mapped: [String: Int] = [:]
        for (k, v) in values { mapped[k.rawValue] = v }
        self.values = mapped
    }

    public subscript(key: StatKey) -> Int {
        get { values[key.rawValue] ?? 60 }
        set { values[key.rawValue] = min(99, max(40, newValue)) }
    }
}

// MARK: - Entities

public struct NFLTeam: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let city: String
    public let name: String
    public let abbr: String
    public let conference: Conference
    public let division: NFLDivision
    public let primaryHex: UInt32
    public let secondaryHex: UInt32
    public let stadiumName: String
    public let playbookStyle: String

    public var fullName: String { "\(city) \(name)" }
}

public struct PlayerTemplate: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let firstName: String
    public let lastName: String
    public let teamAbbr: String
    public let jerseyNumber: Int
    public let position: PlayerPosition
    public let era: PlayerEra
    public let programName: String
    public let tier: MMCardTier
    public let baseOvr: Int
    public let isAuctionable: Bool
    public let quicksellCoins: Int
    public let boostStat: StatKey?
    public let boostAmount: Int
    public let boostScope: BoostScope
    public let headshotUrl: String?
    public let stats: PlayerStats

    public var fullName: String { "\(firstName) \(lastName)" }
}

public enum InstanceStatus: String, Codable, Sendable {
    case roster, bench, auction, setLocked, quicksold
}

public struct PlayerInstance: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let templateId: String
    public let acquiredAt: Date
    public var status: InstanceStatus

    public init(id: UUID = UUID(), templateId: String, acquiredAt: Date = Date(), status: InstanceStatus = .bench) {
        self.id = id
        self.templateId = templateId
        self.acquiredAt = acquiredAt
        self.status = status
    }
}

public enum CollectibleCategory: String, Codable, CaseIterable, Sendable {
    case trophy, promo, domination, master, quicksell, h2hCollectible, seasonCollectible
}

public struct CollectibleTemplate: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let description: String
    public let category: CollectibleCategory
    public let tier: MMCardTier
    public let programName: String
    public let isAuctionable: Bool
    public let quicksellCoins: Int
}

// MARK: - Packs & Sets

public struct PackDefinition: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let category: String // Featured, Player Packs, Bundles
    public let ribbonTag: String? // "NEW" | "#1 ITEM"
    public let costCoins: Int?
    public let costCash: Int?
    public let cardCount: Int
    public let guaranteedElite: Bool
    public let guaranteedGoldCount: Int
    public let trophyCount: Int
    public let eraFilter: PlayerEra?
}

public enum PackRevealItem: Identifiable, Codable, Hashable, Sendable {
    case player(PlayerInstance)
    case collectible(templateId: String, quantity: Int)

    public var id: String {
        switch self {
        case .player(let p): return "p-\(p.id.uuidString)"
        case .collectible(let tid, _): return "c-\(tid)-\(UUID().uuidString)"
        }
    }
}

public struct SetRequirement: Codable, Hashable, Sendable {
    public let slotIndex: Int
    public let label: String
    public let kind: String // "player" | "collectible"
    public let requiredTier: MMCardTier?
    public let requiredCategory: CollectibleCategory?
    public let requiredTemplateId: String?
}

public enum SetCategory: String, Codable, CaseIterable, Sendable {
    case recommended = "Recommended"
    case events = "Events"
    case upgrades = "Upgrades"
    case players = "Players"
    case seasonal = "Seasonal"
}

public struct SetDefinition: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let category: SetCategory
    public let title: String
    public let description: String
    public let requirements: [SetRequirement]
    public let rewardPlayerTemplateId: String?
    public let rewardPackId: String?
    public let rewardCoins: Int
    public let isRepeatable: Bool
}

public struct SetProgressState: Codable, Hashable, Sendable {
    public var slottedPlayerIds: [Int: UUID] = [:]
    public var slottedCollectibles: [Int: String] = [:]
    public var completionsCount: Int = 0
    public var lastCompletedAt: Date?
}

// MARK: - Live Events & Playbook

public enum ChallengeType: String, Codable, Sendable {
    case passingDrill = "Passing Zones"
    case rushingDrill = "Rushing Attack"
    case oklahoma = "Oklahoma Drill"
    case comeback = "4th Qtr Comeback"
    case fgDrill = "Clutch Field Goal"
    case fullQuarter = "Full Quarter"
}

public struct LiveEvent: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let programName: String
    public let description: String
    public let mapX: Double // 0..100
    public let mapY: Double // 0..100
    public let staminaCost: Int
    public let minLevel: Int
    public let starRating: Double
    public let isRepeatable: Bool
    public let challengeType: ChallengeType
    public let difficulty: String
    public let cpuTeamAbbr: String
    public let firstWinCoins: Int
    public let repeatCoins: Int
    public let xpReward: Int
    public let rewardCollectibleId: String?
    public let rewardPackId: String?
    public let expiresMinutesFromNow: Int
    public let isTutorial: Bool
}

public enum PlayCategory: String, Codable, CaseIterable, Sendable {
    case run = "Run"
    case shortPass = "Short Pass"
    case longPass = "Long Pass"
    case playAction = "Play Action"
    case specialTeams = "Special Teams"
    case defense = "Defense"

    public var shortTag: String {
        switch self {
        case .run: return "RUN"
        case .shortPass, .longPass, .playAction: return "PASS"
        case .specialTeams: return "ST"
        case .defense: return "DEF"
        }
    }
}

public struct RoutePoint: Codable, Hashable, Sendable {
    public let dx: Double
    public let dy: Double
}

public struct PlayDefinition: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let unit: LineupUnit
    public let formation: String
    public let name: String
    public let category: PlayCategory
    public let isCounterable: Bool
    public let isSuggested: Bool
    public let primaryTargetLabel: String
    public let routes: [String: [RoutePoint]]
}

// MARK: - Auction House

public enum AuctionStatus: String, Codable, Sendable {
    case active, sold, expired, claimed
}

public struct AuctionListing: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let sellerId: String
    public let sellerName: String
    public let isPlayer: Bool
    public let playerInstance: PlayerInstance?
    public let playerTemplateId: String?
    public let collectibleTemplateId: String?
    public let itemName: String
    public let itemTier: MMCardTier
    public let itemPosition: PlayerPosition?
    public let itemTeamAbbr: String
    public let itemOvr: Int
    public let startPrice: Int
    public var currentBid: Int?
    public let buyNowPrice: Int
    public var highestBidderId: String?
    public let durationHours: Int
    public let expiresAt: Date
    public var status: AuctionStatus
    public var winnerClaimed: Bool = false
    public var sellerClaimed: Bool = false
}

// MARK: - H2H, Seasons, Leagues, Achievements & Profile

public enum H2HDivision: String, Codable, CaseIterable, Sendable {
    case rookie3 = "Rookie III"
    case rookie2 = "Rookie II"
    case rookie1 = "Rookie I"
    case pro3 = "Pro III"
    case pro2 = "Pro II"
    case pro1 = "Pro I"
    case allPro3 = "All-Pro III"
    case allPro2 = "All-Pro II"
    case allPro1 = "All-Pro I"
    case allMadden3 = "All-Madden III"
    case allMadden2 = "All-Madden II"
    case allMadden1 = "All-Madden I"
    case hallOfFame = "Hall of Fame"

    public var minFans: Int {
        switch self {
        case .rookie3: return 0
        case .rookie2: return 2_500
        case .rookie1: return 10_000
        case .pro3: return 25_000
        case .pro2: return 75_000
        case .pro1: return 200_000
        case .allPro3: return 500_000
        case .allPro2: return 1_000_000
        case .allPro1: return 2_000_000
        case .allMadden3: return 3_500_000
        case .allMadden2: return 5_500_000
        case .allMadden1: return 7_500_000
        case .hallOfFame: return 10_000_000
        }
    }

    public static func division(for fans: Int) -> H2HDivision {
        allCases.last(where: { fans >= $0.minFans }) ?? .rookie3
    }
}

public struct PlayLogEntry: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let playName: String
    public let yards: Int
    public let wasCountered: Bool
    public let summary: String

    public init(id: UUID = UUID(), playName: String, yards: Int, wasCountered: Bool, summary: String) {
        self.id = id
        self.playName = playName
        self.yards = yards
        self.wasCountered = wasCountered
        self.summary = summary
    }
}

public struct DriveRecord: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let offenseName: String
    public let driveIndex: Int
    public let plays: [PlayLogEntry]
    public let pointsScored: Int
}

public struct H2HMatch: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let opponentId: String
    public let opponentName: String
    public let opponentTeamAbbr: String
    public let opponentOvr: Int
    public let opponentOffOvr: Int
    public let opponentDefOvr: Int
    public let opponentLevel: Int
    public let opponentGameplanPlayIds: [String]
    public var userScore: Int
    public var opponentScore: Int
    public var driveNumber: Int
    public var isUserTurn: Bool
    public var fanStakes: Int
    public var drives: [DriveRecord]
    public var status: String // active | completed | forfeited
}

public struct SeasonGame: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let weekNumber: Int
    public let roundLabel: String
    public let opponentTeamAbbr: String
    public let isHome: Bool
    public var userScore: Int
    public var cpuScore: Int
    public var quarter: Int
    public var clockSeconds: Int
    public var ballYardline: Int
    public var down: Int
    public var yardsToGo: Int
    public var userHasBall: Bool
    public var playFilm: [PlayLogEntry]
    public var status: String // pending | in_progress | final
}

public struct SeasonCampaign: Codable, Hashable, Sendable {
    public var seasonNumber: Int
    public var userTeamAbbr: String
    public var currentWeek: Int
    public var wins: Int
    public var losses: Int
    public var passingYards: Int
    public var rushingYards: Int
    public var status: String
    public var games: [SeasonGame]
}

public struct LeagueMember: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let displayName: String
    public let teamAbbr: String
    public let ovr: Int
    public let offOvr: Int
    public let defOvr: Int
    public let level: Int
    public let fans: Int
    public var role: String
    public var drivesLeft: Int = 3
    public var pointsAgainst: Int = 0
}

public struct LeagueChatMessage: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let senderName: String
    public let body: String
    public let sentAt: Date
    public let isSystem: Bool
}

public struct LeagueTournament: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let type: String
    public let rivalLeagueName: String
    public var userLeagueScore: Int
    public var rivalLeagueScore: Int
    public var userDrivesRemaining: Int
    public var status: String
}

public struct LeagueState: Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var minOvr: Int
    public var members: [LeagueMember]
    public var chat: [LeagueChatMessage]
    public var activeTournament: LeagueTournament?
    public var passingYardsProgress: Int
    public var rushingYardsProgress: Int
    public var seasonWinsProgress: Int
}

public struct InboxItem: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let body: String
    public let coins: Int
    public let cash: Int
    public let packId: String?
    public let playerTemplateId: String?
    public var isClaimed: Bool
    public let isNewsOnly: Bool
    public let createdAt: Date
}

public struct AchievementGoal: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let category: String
    public let title: String
    public let description: String
    public let targetValue: Int
    public var currentValue: Int
    public let rewardCoins: Int
    public let rewardCash: Int
    public let rewardPlayerTemplateId: String?
    public var isClaimed: Bool
}

public struct ControlPreferences: Codable, Hashable, Sendable {
    public var useSkillButton: Bool = true
    public var autoSprint: Bool = true
    public var cameraWide: Bool = true
    public var sfxVolume: Double = 0.8
    public var crowdVolume: Double = 0.6
}

public enum OnboardingStep: String, Codable, Sendable {
    case enterName, pickTeam, starterPack, introDrill, complete
}

public struct UserProfile: Codable, Hashable, Sendable {
    public var uidDisplay: String
    public var displayName: String
    public var favoriteTeamAbbr: String
    public var linkedProvider: String
    public var onboardingStep: OnboardingStep
    public var level: Int
    public var xp: Int
    public var staminaCurrent: Int
    public var staminaMax: Int
    public var staminaUpdatedAt: Date
    public var coins: Int
    public var maddenCash: Int
    public var fansTotal: Int
    public var teamOvr: Int
    public var offenseOvr: Int
    public var defenseOvr: Int
    public var specialOvr: Int
    public var controlPrefs: ControlPreferences

    public var division: H2HDivision {
        H2HDivision.division(for: fansTotal)
    }

    public var xpToNextLevel: Int {
        level * 250 + 250
    }
}
