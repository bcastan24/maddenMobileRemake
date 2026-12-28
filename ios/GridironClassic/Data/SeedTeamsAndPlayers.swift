import Foundation

public enum SeedTeamsAndPlayers {
    // MARK: - All 32 NFL Franchises
    public static let teams: [NFLTeam] = [
        NFLTeam(id: "BUF", city: "Buffalo", name: "Bills", abbr: "BUF", conference: .AFC, division: .east, primaryHex: 0x00338D, secondaryHex: 0xC60C30, stadiumName: "Highmark Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "MIA", city: "Miami", name: "Dolphins", abbr: "MIA", conference: .AFC, division: .east, primaryHex: 0x008E97, secondaryHex: 0xFC4C02, stadiumName: "Hard Rock Stadium", playbookStyle: "spread"),
        NFLTeam(id: "NE", city: "New England", name: "Patriots", abbr: "NE", conference: .AFC, division: .east, primaryHex: 0x002244, secondaryHex: 0xC60C30, stadiumName: "Gillette Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "NYJ", city: "New York", name: "Jets", abbr: "NYJ", conference: .AFC, division: .east, primaryHex: 0x125740, secondaryHex: 0xFFFFFF, stadiumName: "MetLife Stadium", playbookStyle: "balanced"),
        NFLTeam(id: "BAL", city: "Baltimore", name: "Ravens", abbr: "BAL", conference: .AFC, division: .north, primaryHex: 0x241773, secondaryHex: 0x9E7C0C, stadiumName: "M&T Bank Stadium", playbookStyle: "power_run"),
        NFLTeam(id: "CIN", city: "Cincinnati", name: "Bengals", abbr: "CIN", conference: .AFC, division: .north, primaryHex: 0xFB4F14, secondaryHex: 0x000000, stadiumName: "Paycor Stadium", playbookStyle: "spread"),
        NFLTeam(id: "CLE", city: "Cleveland", name: "Browns", abbr: "CLE", conference: .AFC, division: .north, primaryHex: 0x311D00, secondaryHex: 0xFF3C00, stadiumName: "Huntington Bank Field", playbookStyle: "power_run"),
        NFLTeam(id: "PIT", city: "Pittsburgh", name: "Steelers", abbr: "PIT", conference: .AFC, division: .north, primaryHex: 0x101820, secondaryHex: 0xFFB612, stadiumName: "Acrisure Stadium", playbookStyle: "balanced"),
        NFLTeam(id: "HOU", city: "Houston", name: "Texans", abbr: "HOU", conference: .AFC, division: .south, primaryHex: 0x03202F, secondaryHex: 0xA71930, stadiumName: "NRG Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "IND", city: "Indianapolis", name: "Colts", abbr: "IND", conference: .AFC, division: .south, primaryHex: 0x002C5F, secondaryHex: 0xA2AAAD, stadiumName: "Lucas Oil Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "JAX", city: "Jacksonville", name: "Jaguars", abbr: "JAX", conference: .AFC, division: .south, primaryHex: 0x006778, secondaryHex: 0xD7A22A, stadiumName: "EverBank Stadium", playbookStyle: "balanced"),
        NFLTeam(id: "TEN", city: "Tennessee", name: "Titans", abbr: "TEN", conference: .AFC, division: .south, primaryHex: 0x0C2340, secondaryHex: 0x4B92DB, stadiumName: "Nissan Stadium", playbookStyle: "power_run"),
        NFLTeam(id: "DEN", city: "Denver", name: "Broncos", abbr: "DEN", conference: .AFC, division: .west, primaryHex: 0x002244, secondaryHex: 0xFB4F14, stadiumName: "Empower Field", playbookStyle: "balanced"),
        NFLTeam(id: "KC", city: "Kansas City", name: "Chiefs", abbr: "KC", conference: .AFC, division: .west, primaryHex: 0xE31837, secondaryHex: 0xFFB81C, stadiumName: "Arrowhead Stadium", playbookStyle: "spread"),
        NFLTeam(id: "LV", city: "Las Vegas", name: "Raiders", abbr: "LV", conference: .AFC, division: .west, primaryHex: 0x111418, secondaryHex: 0xA5ACAF, stadiumName: "Allegiant Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "LAC", city: "Los Angeles", name: "Chargers", abbr: "LAC", conference: .AFC, division: .west, primaryHex: 0x0080C6, secondaryHex: 0xFFC20E, stadiumName: "SoFi Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "DAL", city: "Dallas", name: "Cowboys", abbr: "DAL", conference: .NFC, division: .east, primaryHex: 0x003594, secondaryHex: 0x869397, stadiumName: "AT&T Stadium", playbookStyle: "balanced"),
        NFLTeam(id: "NYG", city: "New York", name: "Giants", abbr: "NYG", conference: .NFC, division: .east, primaryHex: 0x0B2265, secondaryHex: 0xA71930, stadiumName: "MetLife Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "PHI", city: "Philadelphia", name: "Eagles", abbr: "PHI", conference: .NFC, division: .east, primaryHex: 0x004C54, secondaryHex: 0xA5ACAF, stadiumName: "Lincoln Financial Field", playbookStyle: "power_run"),
        NFLTeam(id: "WAS", city: "Washington", name: "Commanders", abbr: "WAS", conference: .NFC, division: .east, primaryHex: 0x5A1414, secondaryHex: 0xFFB612, stadiumName: "Northwest Stadium", playbookStyle: "spread"),
        NFLTeam(id: "CHI", city: "Chicago", name: "Bears", abbr: "CHI", conference: .NFC, division: .north, primaryHex: 0x0B162A, secondaryHex: 0xC83803, stadiumName: "Soldier Field", playbookStyle: "power_run"),
        NFLTeam(id: "DET", city: "Detroit", name: "Lions", abbr: "DET", conference: .NFC, division: .north, primaryHex: 0x0076B6, secondaryHex: 0xB0B7BC, stadiumName: "Ford Field", playbookStyle: "balanced"),
        NFLTeam(id: "GB", city: "Green Bay", name: "Packers", abbr: "GB", conference: .NFC, division: .north, primaryHex: 0x203731, secondaryHex: 0xFFB612, stadiumName: "Lambeau Field", playbookStyle: "west_coast"),
        NFLTeam(id: "MIN", city: "Minnesota", name: "Vikings", abbr: "MIN", conference: .NFC, division: .north, primaryHex: 0x4F2683, secondaryHex: 0xFFC62F, stadiumName: "U.S. Bank Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "ATL", city: "Atlanta", name: "Falcons", abbr: "ATL", conference: .NFC, division: .south, primaryHex: 0xA71930, secondaryHex: 0x000000, stadiumName: "Mercedes-Benz Stadium", playbookStyle: "spread"),
        NFLTeam(id: "CAR", city: "Carolina", name: "Panthers", abbr: "CAR", conference: .NFC, division: .south, primaryHex: 0x0085CA, secondaryHex: 0x101820, stadiumName: "Bank of America Stadium", playbookStyle: "power_run"),
        NFLTeam(id: "NO", city: "New Orleans", name: "Saints", abbr: "NO", conference: .NFC, division: .south, primaryHex: 0xD3BC8D, secondaryHex: 0x101820, stadiumName: "Caesars Superdome", playbookStyle: "west_coast"),
        NFLTeam(id: "TB", city: "Tampa Bay", name: "Buccaneers", abbr: "TB", conference: .NFC, division: .south, primaryHex: 0xD50A0A, secondaryHex: 0x34302B, stadiumName: "Raymond James Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "ARI", city: "Arizona", name: "Cardinals", abbr: "ARI", conference: .NFC, division: .west, primaryHex: 0x97233F, secondaryHex: 0xFFB612, stadiumName: "State Farm Stadium", playbookStyle: "spread"),
        NFLTeam(id: "LAR", city: "Los Angeles", name: "Rams", abbr: "LAR", conference: .NFC, division: .west, primaryHex: 0x003594, secondaryHex: 0xFFA300, stadiumName: "SoFi Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "SF", city: "San Francisco", name: "49ers", abbr: "SF", conference: .NFC, division: .west, primaryHex: 0xAA0000, secondaryHex: 0xB3995D, stadiumName: "Levi's Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "SEA", city: "Seattle", name: "Seahawks", abbr: "SEA", conference: .NFC, division: .west, primaryHex: 0x002244, secondaryHex: 0x69BE28, stadiumName: "Lumen Field", playbookStyle: "power_run")
    ]

    public static func team(abbr: String) -> NFLTeam {
        teams.first(where: { $0.abbr == abbr }) ?? teams[0]
    }

    private static func makeStats(pos: PlayerPosition, ovr: Int, spdDelta: Int = 0, strDelta: Int = 0) -> PlayerStats {
        let base = max(52, min(97, ovr))
        var s = PlayerStats([
            .SPD: base + spdDelta, .STR: base - 4 + strDelta, .AGI: base, .ACC: base + spdDelta,
            .AWR: base + 1, .CAT: base - 10, .CIT: base - 12, .RTE: base - 12,
            .THP: 55, .THA: 55, .TAS: 55, .TAM: 55, .TAD: 55,
            .TRK: base - 10, .ELU: base - 8, .BCV: base - 8, .PBK: 55, .RBK: 55,
            .TAK: 55, .HTP: 55, .PWM: 55, .FNM: 55, .BSH: 55, .MCV: 55, .ZCV: 55, .PRS: 55,
            .KPW: 50, .KAC: 50
        ])
        switch pos {
        case .QB: s[.THP] = base + 3; s[.THA] = base + 2; s[.TAS] = base + 3; s[.TAM] = base + 1; s[.TAD] = base
        case .HB, .FB: s[.TRK] = base + 2 + strDelta; s[.ELU] = base + 1; s[.BCV] = base + 2; s[.CAT] = base - 4; s[.RBK] = pos == .FB ? base + 4 : 62
        case .WR: s[.CAT] = base + 3; s[.CIT] = base + 1; s[.RTE] = base + 2; s[.SPD] = base + 3 + spdDelta
        case .TE: s[.CAT] = base + 1; s[.CIT] = base + 2; s[.RTE] = base; s[.RBK] = base - 2; s[.STR] = base + 2
        case .OT, .OG, .C: s[.PBK] = base + 3; s[.RBK] = base + 3; s[.STR] = base + 4; s[.SPD] = max(55, base - 18)
        case .DE, .DT: s[.PWM] = base + 2; s[.FNM] = base; s[.BSH] = base + 3; s[.TAK] = base + 2; s[.STR] = base + 3
        case .OLB, .MLB: s[.TAK] = base + 3; s[.HTP] = base + 2; s[.BSH] = base + 1; s[.ZCV] = base - 3; s[.PWM] = base - 2
        case .CB, .S: s[.MCV] = pos == .CB ? base + 3 : base - 2; s[.ZCV] = base + 2; s[.PRS] = base; s[.TAK] = pos == .S ? base + 2 : base - 5; s[.SPD] = base + 3 + spdDelta
        case .K, .P: s[.KPW] = base + 3; s[.KAC] = base + 2; s[.SPD] = 62
        case .KR, .PR: s[.SPD] = base + 5 + spdDelta; s[.ELU] = base + 4; s[.AGI] = base + 4; s[.BCV] = base + 3; s[.CAT] = base + 1
        }
        return s
    }

    private static func card(
        _ id: String,
        _ first: String,
        _ last: String,
        _ team: String,
        _ jersey: Int,
        _ pos: PlayerPosition,
        _ era: PlayerEra,
        _ program: String,
        _ tier: MMCardTier,
        _ ovr: Int,
        espnId: Int? = nil,
        auctionable: Bool = true,
        boostStat: StatKey? = nil,
        boostAmt: Int = 0,
        boostScope: BoostScope = .none,
        spdDelta: Int = 0,
        strDelta: Int = 0
    ) -> PlayerTemplate {
        let qs: Int
        switch tier {
        case .bronze: qs = 50
        case .silver: qs = 150
        case .gold: qs = 500
        case .elite: qs = 2_500
        case .master: qs = 0
        }
        let headshot = espnId.map { "https://a.espncdn.com/i/headshots/nfl/players/full/\($0).png" }
        return PlayerTemplate(
            id: id,
            firstName: first,
            lastName: last,
            teamAbbr: team,
            jerseyNumber: jersey,
            position: pos,
            era: era,
            programName: program,
            tier: tier,
            baseOvr: ovr,
            isAuctionable: auctionable,
            quicksellCoins: qs,
            boostStat: boostStat,
            boostAmount: boostAmt,
            boostScope: boostScope,
            headshotUrl: headshot,
            stats: makeStats(pos: pos, ovr: ovr, spdDelta: spdDelta, strDelta: strDelta)
        )
    }

    public static let players: [PlayerTemplate] = [
        // 2015–2016 Masters & Iconic Programs
        card("mm_obj_99", "Odell", "Beckham Jr.", "NYG", 13, .WR, .classic2015, "Mobile Master", .master, 99, espnId: 16733, auctionable: false, boostStat: .AWR, boostAmt: 5, boostScope: .team, spdDelta: 4),
        card("dom_gronk_99", "Rob", "Gronkowski", "NE", 87, .TE, .classic2015, "Domination", .master, 99, espnId: 13229, auctionable: false, boostStat: .STR, boostAmt: 5, boostScope: .team, strDelta: 5),
        card("gnt_lynch_99", "Marshawn", "Lynch", "SEA", 24, .HB, .classic2015, "Gauntlet", .master, 99, espnId: 10456, auctionable: false, boostStat: .TRK, boostAmt: 3, boostScope: .team, strDelta: 4),
        card("sb_von_99", "Von", "Miller", "DEN", 58, .OLB, .classic2015, "SB 50 MVP", .master, 99, espnId: 13976, auctionable: false, boostStat: .FNM, boostAmt: 2, boostScope: .team, spdDelta: 3),
        card("lvl_rice_99", "Jerry", "Rice", "SF", 80, .WR, .retroLegend, "League Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 2, boostScope: .team),
        card("lvl_emmitt_99", "Emmitt", "Smith", "DAL", 22, .HB, .retroLegend, "League Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 2, boostScope: .team),
        card("lvl_hester_99", "Devin", "Hester", "CHI", 23, .KR, .retroLegend, "League Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 2, boostScope: .team, spdDelta: 5),

        // Retro Legends & Themed Programs
        card("uf_bo_99", "Bo", "Jackson", "LV", 34, .HB, .themedProgram, "Ultimate Freeze", .master, 99, boostStat: .SPD, boostAmt: 2, boostScope: .team, spdDelta: 5, strDelta: 4),
        card("uf_strahan_97", "Michael", "Strahan", "NYG", 92, .DE, .themedProgram, "Ultimate Freeze", .elite, 97, boostStat: .PWM, boostAmt: 2, boostScope: .team, strDelta: 3),
        card("mf_lewis_99", "Ray", "Lewis", "BAL", 52, .MLB, .themedProgram, "Most Feared", .master, 99, boostStat: .TAK, boostAmt: 3, boostScope: .team, strDelta: 4),
        card("mf_ntl_98", "Night Train", "Lane", "DET", 81, .CB, .themedProgram, "Most Feared", .elite, 98, boostStat: .STR, boostAmt: 2, boostScope: .team, strDelta: 4),
        card("mf_dawkins_97", "Brian", "Dawkins", "PHI", 20, .S, .themedProgram, "Most Feared", .elite, 97, boostStat: .HTP, boostAmt: 3, boostScope: .team),
        card("fb_vick_96", "Michael", "Vick", "ATL", 7, .QB, .themedProgram, "Flashback", .elite, 96, boostStat: .SPD, boostAmt: 2, boostScope: .team, spdDelta: 6),
        card("fb_cj2k_95", "Chris", "Johnson", "TEN", 28, .HB, .themedProgram, "Flashback", .elite, 95, boostStat: .SPD, boostAmt: 2, boostScope: .team, spdDelta: 6),
        card("fb_peppers_95", "Julius", "Peppers", "CAR", 90, .DE, .themedProgram, "Flashback", .elite, 95, boostStat: .ACC, boostAmt: 2, boostScope: .team),
        card("ul_barry_99", "Barry", "Sanders", "DET", 20, .HB, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 4),
        card("ul_moss_99", "Randy", "Moss", "MIN", 84, .WR, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 5),
        card("ul_lt_99", "Lawrence", "Taylor", "NYG", 56, .OLB, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 3, strDelta: 3),
        card("ul_deion_99", "Deion", "Sanders", "DAL", 21, .CB, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 5),
        card("ul_peyton_98", "Peyton", "Manning", "IND", 18, .QB, .retroLegend, "Ultimate Legend", .elite, 98, spdDelta: -6),
        card("ul_payton_98", "Walter", "Payton", "CHI", 34, .HB, .retroLegend, "Ultimate Legend", .elite, 98),
        card("ul_reed_98", "Ed", "Reed", "BAL", 20, .S, .retroLegend, "Ultimate Legend", .elite, 98, spdDelta: 2),
        card("ul_ogden_97", "Jonathan", "Ogden", "BAL", 75, .OT, .retroLegend, "Ultimate Legend", .elite, 97, strDelta: 4),
        card("ul_allen_97", "Larry", "Allen", "DAL", 73, .OG, .retroLegend, "Ultimate Legend", .elite, 97, strDelta: 5),
        card("ul_kelce_96", "Jason", "Kelce", "PHI", 62, .C, .retroLegend, "Ultimate Legend", .elite, 96, espnId: 14124),
        card("ul_vinatieri_96", "Adam", "Vinatieri", "NE", 4, .K, .retroLegend, "Ultimate Legend", .elite, 96),
        card("ul_guy_95", "Ray", "Guy", "LV", 8, .P, .retroLegend, "Ultimate Legend", .elite, 95),
        card("ch_bush_93", "Reggie", "Bush", "NO", 25, .HB, .themedProgram, "Campus Hero", .elite, 93, spdDelta: 4),
        card("cw_mays_92", "Taylor", "Mays", "CIN", 26, .S, .themedProgram, "Combine Warrior", .elite, 92, spdDelta: 4),

        // Today's 2025–2026 NFL Stars (with public athlete headshot IDs + uniform fallback)
        card("cur_mahomes_97", "Patrick", "Mahomes", "KC", 15, .QB, .current2026, "Team MVP", .elite, 97, espnId: 3139477),
        card("cur_allen_97", "Josh", "Allen", "BUF", 17, .QB, .current2026, "Base Elite", .elite, 97, espnId: 3918298, strDelta: 3),
        card("cur_lamar_96", "Lamar", "Jackson", "BAL", 8, .QB, .current2026, "Base Elite", .elite, 96, espnId: 3916387, spdDelta: 6),
        card("cur_burrow_94", "Joe", "Burrow", "CIN", 9, .QB, .current2026, "Base Elite", .elite, 94, espnId: 3915511),
        card("cur_daniels_91", "Jayden", "Daniels", "WAS", 5, .QB, .current2026, "TOTW", .elite, 91, espnId: 4426348, spdDelta: 4),
        card("cur_saquon_97", "Saquon", "Barkley", "PHI", 26, .HB, .current2026, "Team MVP", .elite, 97, espnId: 3929630, spdDelta: 3),
        card("cur_henry_96", "Derrick", "Henry", "BAL", 22, .HB, .current2026, "Base Elite", .elite, 96, espnId: 3043078, strDelta: 5),
        card("cur_bijan_93", "Bijan", "Robinson", "ATL", 7, .HB, .current2026, "Base Elite", .elite, 93, espnId: 4430807),
        card("cur_gibbs_92", "Jahmyr", "Gibbs", "DET", 26, .HB, .current2026, "TOTW", .elite, 92, espnId: 4429795, spdDelta: 4),
        card("cur_juszczyk_88", "Kyle", "Juszczyk", "SF", 44, .FB, .current2026, "Base Elite", .elite, 88, espnId: 16002),
        card("cur_jj_97", "Justin", "Jefferson", "MIN", 18, .WR, .current2026, "Base Elite", .elite, 97, espnId: 4262921, spdDelta: 2),
        card("cur_chase_96", "Ja'Marr", "Chase", "CIN", 1, .WR, .current2026, "Team MVP", .elite, 96, espnId: 4362628, spdDelta: 3),
        card("cur_lamb_94", "CeeDee", "Lamb", "DAL", 88, .WR, .current2026, "Base Elite", .elite, 94, espnId: 4241389),
        card("cur_hill_94", "Tyreek", "Hill", "MIA", 10, .WR, .current2026, "Base Elite", .elite, 94, espnId: 3116406, spdDelta: 6),
        card("cur_arsb_93", "Amon-Ra", "St. Brown", "DET", 14, .WR, .current2026, "Base Elite", .elite, 93, espnId: 4374302),
        card("cur_kelce_94", "Travis", "Kelce", "KC", 87, .TE, .current2026, "Base Elite", .elite, 94, espnId: 15847),
        card("cur_kittle_93", "George", "Kittle", "SF", 85, .TE, .current2026, "Base Elite", .elite, 93, espnId: 3040151, strDelta: 3),
        card("cur_bowers_91", "Brock", "Bowers", "LV", 89, .TE, .current2026, "TOTW", .elite, 91, espnId: 4432665),
        card("cur_sewell_95", "Penei", "Sewell", "DET", 58, .OT, .current2026, "Base Elite", .elite, 95, espnId: 4373825),
        card("cur_twilliams_95", "Trent", "Williams", "SF", 71, .OT, .current2026, "Base Elite", .elite, 95, espnId: 13241, strDelta: 3),
        card("cur_lane_93", "Lane", "Johnson", "PHI", 65, .OT, .current2026, "Base Elite", .elite, 93, espnId: 15797),
        card("cur_wirfs_92", "Tristan", "Wirfs", "TB", 78, .OT, .current2026, "Base Elite", .elite, 92, espnId: 4240589),
        card("cur_martin_93", "Zack", "Martin", "DAL", 70, .OG, .current2026, "Base Elite", .elite, 93, espnId: 16709),
        card("cur_lindstrom_91", "Chris", "Lindstrom", "ATL", 63, .OG, .current2026, "Base Elite", .elite, 91, espnId: 3915442),
        card("cur_thuney_90", "Joe", "Thuney", "KC", 62, .OG, .current2026, "Base Elite", .elite, 90, espnId: 2577773),
        card("cur_humphrey_94", "Creed", "Humphrey", "KC", 52, .C, .current2026, "Base Elite", .elite, 94, espnId: 4241985),
        card("cur_ragnow_91", "Frank", "Ragnow", "DET", 77, .C, .current2026, "Base Elite", .elite, 91, espnId: 3127290),
        card("cur_garrett_97", "Myles", "Garrett", "CLE", 95, .DE, .current2026, "Team MVP", .elite, 97, espnId: 3122132, strDelta: 3),
        card("cur_bosa_95", "Nick", "Bosa", "SF", 97, .DE, .current2026, "Base Elite", .elite, 95, espnId: 4040605),
        card("cur_hutch_92", "Aidan", "Hutchinson", "DET", 97, .DE, .current2026, "TOTW", .elite, 92, espnId: 4372099),
        card("cur_parsons_96", "Micah", "Parsons", "DAL", 11, .OLB, .current2026, "Base Elite", .elite, 96, espnId: 4361423, spdDelta: 4),
        card("cur_watt_96", "T.J.", "Watt", "PIT", 90, .OLB, .current2026, "Base Elite", .elite, 96, espnId: 3045282),
        card("cur_jones_95", "Chris", "Jones", "KC", 95, .DT, .current2026, "Base Elite", .elite, 95, espnId: 3044859),
        card("cur_lawrence_94", "Dexter", "Lawrence", "NYG", 97, .DT, .current2026, "Base Elite", .elite, 94, espnId: 4035483, strDelta: 4),
        card("cur_qwill_91", "Quinnen", "Williams", "NYJ", 95, .DT, .current2026, "Base Elite", .elite, 91, espnId: 4040982),
        card("cur_warner_96", "Fred", "Warner", "SF", 54, .MLB, .current2026, "Base Elite", .elite, 96, espnId: 3120348),
        card("cur_roquan_93", "Roquan", "Smith", "BAL", 0, .MLB, .current2026, "Base Elite", .elite, 93, espnId: 3915189),
        card("cur_ps2_96", "Patrick", "Surtain II", "DEN", 2, .CB, .current2026, "Team MVP", .elite, 96, espnId: 4372012),
        card("cur_sauce_95", "Sauce", "Gardner", "NYJ", 1, .CB, .current2026, "Base Elite", .elite, 95, espnId: 4427250),
        card("cur_stingley_92", "Derek", "Stingley Jr.", "HOU", 24, .CB, .current2026, "TOTW", .elite, 92, espnId: 4429004),
        card("cur_hamilton_94", "Kyle", "Hamilton", "BAL", 14, .S, .current2026, "Base Elite", .elite, 94, espnId: 4575431),
        card("cur_winfield_93", "Antoine", "Winfield Jr.", "TB", 31, .S, .current2026, "Base Elite", .elite, 93, espnId: 4034790),
        card("cur_bates_91", "Jessie", "Bates III", "ATL", 3, .S, .current2026, "Base Elite", .elite, 91, espnId: 3917574),
        card("cur_aubrey_93", "Brandon", "Aubrey", "DAL", 17, .K, .current2026, "TOTW", .elite, 93, espnId: 3953687),
        card("cur_tucker_91", "Justin", "Tucker", "BAL", 9, .K, .current2026, "Base Elite", .elite, 91, espnId: 15683),
        card("cur_fox_90", "Jack", "Fox", "DET", 3, .P, .current2026, "Base Elite", .elite, 90, espnId: 3916922),
        card("cur_shaheed_90", "Rashid", "Shaheed", "NO", 22, .KR, .current2026, "TOTW", .elite, 90, espnId: 4032473, spdDelta: 5),
        card("cur_duvernay_88", "Devin", "Duvernay", "JAX", 13, .PR, .current2026, "Base Elite", .elite, 88, espnId: 4039050, spdDelta: 3),

        // 2015–2016 Era Classics + Gold/Silver/Bronze Depth
        card("cl16_cam_96", "Cam", "Newton", "CAR", 1, .QB, .classic2015, "NFL Honors", .elite, 96, espnId: 13994, strDelta: 3),
        card("cl16_brady_90", "Tom", "Brady", "NE", 12, .QB, .classic2015, "Base Elite", .elite, 90, espnId: 2330, spdDelta: -6),
        card("cl16_rodgers_95", "Aaron", "Rodgers", "GB", 12, .QB, .classic2015, "RTTP", .elite, 95, espnId: 8439),
        card("cl16_ap_94", "Adrian", "Peterson", "MIN", 28, .HB, .classic2015, "Base Elite", .elite, 94, strDelta: 2),
        card("cl16_ivory_83", "Chris", "Ivory", "NYJ", 33, .HB, .classic2015, "TOTW", .gold, 83),
        card("cl16_morris_83", "Alfred", "Morris", "WAS", 46, .HB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_ab_96", "Antonio", "Brown", "PIT", 84, .WR, .classic2015, "TOTY", .elite, 96),
        card("cl16_julio_95", "Julio", "Jones", "ATL", 11, .WR, .classic2015, "Base Elite", .elite, 95),
        card("cl16_marshall_86", "Brandon", "Marshall", "NYJ", 15, .WR, .classic2015, "Base Elite", .elite, 86),
        card("cl16_kuechly_96", "Luke", "Kuechly", "CAR", 59, .MLB, .classic2015, "TOTY", .elite, 96),
        card("cl16_kam_96", "Kam", "Chancellor", "SEA", 31, .S, .classic2015, "TOTY", .elite, 96, strDelta: 3),
        card("cl16_sherman_95", "Richard", "Sherman", "SEA", 25, .CB, .classic2015, "Base Elite", .elite, 95),
        card("cl16_jjwatt_98", "J.J.", "Watt", "HOU", 99, .DE, .classic2015, "NFL Honors", .elite, 98, strDelta: 4),
        card("cl16_patpete_94", "Patrick", "Peterson", "ARI", 21, .CB, .classic2015, "Base Elite", .elite, 94),
        card("cl16_norman_93", "Josh", "Norman", "CAR", 24, .CB, .classic2015, "RTTP", .elite, 93),
        card("cl16_rucker_86", "Frostee", "Rucker", "ARI", 98, .DE, .classic2015, "Base Elite", .elite, 86),
        card("cl16_dumervil_83", "Elvis", "Dumervil", "BAL", 58, .OLB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_alonso_82", "Kiko", "Alonso", "PHI", 50, .MLB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_barwin_82", "Connor", "Barwin", "PHI", 98, .OLB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_mcphee_83", "Pernell", "McPhee", "CHI", 92, .OLB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_smith_83", "Jimmy", "Smith", "BAL", 22, .CB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_grimes_83", "Brent", "Grimes", "MIA", 21, .CB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_mathis_82", "Rashean", "Mathis", "DET", 31, .CB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_slay_82", "Darius", "Slay", "DET", 23, .CB, .classic2015, "Base Gold", .gold, 82, espnId: 15863),
        card("cl16_allen_83", "Nate", "Allen", "LV", 20, .S, .classic2015, "Base Gold", .gold, 83),
        card("cl16_stewart_82", "Darian", "Stewart", "DEN", 26, .S, .classic2015, "Base Gold", .gold, 82),
        card("cl16_williams_84", "Dan", "Williams", "LV", 92, .DT, .classic2015, "Base Gold", .gold, 84),
        card("cl16_knighton_83", "Terrance", "Knighton", "WAS", 98, .DT, .classic2015, "Base Gold", .gold, 83),
        card("cl16_daniels_83", "Mike", "Daniels", "GB", 76, .DE, .classic2015, "Base Gold", .gold, 83),

        // Gold Depth
        card("g_qb_stroud_84", "C.J.", "Stroud", "HOU", 7, .QB, .current2026, "Base Gold", .gold, 84, espnId: 4432577),
        card("g_qb_purdy_82", "Brock", "Purdy", "SF", 13, .QB, .current2026, "Base Gold", .gold, 82, espnId: 4361741),
        card("g_hb_kyren_82", "Kyren", "Williams", "LAR", 23, .HB, .current2026, "Base Gold", .gold, 82, espnId: 4430737),
        card("g_fb_ingold_80", "Alec", "Ingold", "MIA", 30, .FB, .current2026, "Base Gold", .gold, 80, espnId: 3915376),
        card("g_wr_puka_84", "Puka", "Nacua", "LAR", 17, .WR, .current2026, "Base Gold", .gold, 84, espnId: 4426515),
        card("g_wr_wilson_83", "Garrett", "Wilson", "NYJ", 5, .WR, .current2026, "Base Gold", .gold, 83, espnId: 4569618),
        card("g_te_laporta_84", "Sam", "LaPorta", "DET", 87, .TE, .current2026, "Base Gold", .gold, 84, espnId: 4430027),
        card("g_ot_alt_82", "Joe", "Alt", "LAC", 76, .OT, .current2026, "Base Gold", .gold, 82, espnId: 4567048),
        card("g_ot_darrisaw_83", "Christian", "Darrisaw", "MIN", 71, .OT, .current2026, "Base Gold", .gold, 83, espnId: 4361487),
        card("g_og_nelson_84", "Quenton", "Nelson", "IND", 56, .OG, .current2026, "Base Gold", .gold, 84, espnId: 3129308),
        card("g_og_bitonio_82", "Joel", "Bitonio", "CLE", 75, .OG, .current2026, "Base Gold", .gold, 82, espnId: 16779),
        card("g_c_linderbaum_83", "Tyler", "Linderbaum", "BAL", 64, .C, .current2026, "Base Gold", .gold, 83, espnId: 4372053),
        card("g_k_butker_83", "Harrison", "Butker", "KC", 7, .K, .current2026, "Base Gold", .gold, 83, espnId: 3055899),
        card("g_p_dickson_81", "Michael", "Dickson", "SEA", 4, .P, .current2026, "Base Gold", .gold, 81, espnId: 3728265),
        card("g_kr_turpin_82", "KaVontae", "Turpin", "DAL", 9, .KR, .current2026, "Base Gold", .gold, 82, espnId: 3915195, spdDelta: 4),
        card("g_pr_marcus_80", "Marcus", "Jones", "NE", 25, .PR, .current2026, "Base Gold", .gold, 80, espnId: 4243330, spdDelta: 3),

        // Silver Tier
        card("s_qb_1", "Geno", "Smith", "SEA", 7, .QB, .current2026, "Base Silver", .silver, 74, espnId: 15864),
        card("s_hb_1", "Rhamondre", "Stevenson", "NE", 38, .HB, .current2026, "Base Silver", .silver, 74, espnId: 4569173),
        card("s_fb_1", "Patrick", "Ricard", "BAL", 42, .FB, .current2026, "Base Silver", .silver, 73, espnId: 3051738),
        card("s_wr_1", "Jakobi", "Meyers", "LV", 16, .WR, .current2026, "Base Silver", .silver, 74, espnId: 3916433),
        card("s_wr_2", "Brenton", "Bersin", "CAR", 11, .WR, .classic2015, "Base Silver", .silver, 68),
        card("s_te_1", "Cole", "Kmet", "CHI", 85, .TE, .current2026, "Base Silver", .silver, 73, espnId: 4258595),
        card("s_ot_1", "Dawand", "Jones", "CLE", 79, .OT, .current2026, "Base Silver", .silver, 72),
        card("s_og_1", "Jeff", "Linkenbach", "IND", 72, .OG, .classic2015, "Base Silver", .silver, 69),
        card("s_c_1", "Lloyd", "Cushenberry", "TEN", 79, .C, .current2026, "Base Silver", .silver, 72),
        card("s_de_1", "Josh", "Sweat", "PHI", 19, .DE, .current2026, "Base Silver", .silver, 74),
        card("s_dt_1", "B.J.", "Hill", "CIN", 92, .DT, .current2026, "Base Silver", .silver, 73),
        card("s_olb_1", "Boye", "Mafe", "SEA", 53, .OLB, .current2026, "Base Silver", .silver, 73),
        card("s_mlb_1", "Ernest", "Jones", "SEA", 13, .MLB, .current2026, "Base Silver", .silver, 74),
        card("s_cb_1", "Trae", "Waynes", "MIN", 26, .CB, .classic2015, "Base Silver", .silver, 72),
        card("s_s_1", "Julian", "Love", "SEA", 20, .S, .current2026, "Base Silver", .silver, 74),
        card("s_k_1", "Jake", "Elliott", "PHI", 4, .K, .current2026, "Base Silver", .silver, 73),
        card("s_p_1", "Tommy", "Townsend", "HOU", 6, .P, .current2026, "Base Silver", .silver, 72),
        card("s_kr_1", "Keisean", "Nixon", "GB", 25, .KR, .current2026, "Base Silver", .silver, 73),
        card("s_pr_1", "Kalif", "Raymond", "DET", 11, .PR, .current2026, "Base Silver", .silver, 72),

        // Bronze Starters
        card("b_qb_1", "Chase", "Daniel", "KC", 10, .QB, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_hb_1", "Knile", "Davis", "KC", 34, .HB, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_fb_1", "Anthony", "Sherman", "KC", 42, .FB, .classic2015, "Starter", .bronze, 60, auctionable: false),
        card("b_wr_1", "Albert", "Wilson", "KC", 12, .WR, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_wr_2", "Chris", "Conley", "KC", 17, .WR, .classic2015, "Starter", .bronze, 60, auctionable: false),
        card("b_te_1", "Demetrius", "Harris", "KC", 84, .TE, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_ot_1", "Mitchell", "Van Dyk", "PIT", 69, .OT, .classic2015, "Starter", .bronze, 60),
        card("b_og_1", "Zach", "Fulton", "KC", 73, .OG, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_c_1", "Mitch", "Morse", "KC", 61, .C, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_de_1", "Mike", "Catapano", "KC", 90, .DE, .classic2015, "Starter", .bronze, 60, auctionable: false),
        card("b_dt_1", "Jaye", "Howard", "KC", 96, .DT, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_olb_1", "Dee", "Ford", "KC", 55, .OLB, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_mlb_1", "Josh", "Mauga", "KC", 90, .MLB, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_cb_1", "Phillip", "Gaines", "KC", 23, .CB, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_s_1", "Ron", "Parker", "KC", 38, .S, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_k_1", "Cairo", "Santos", "KC", 5, .K, .classic2015, "Starter", .bronze, 63, auctionable: false),
        card("b_p_1", "Dustin", "Colquitt", "KC", 2, .P, .classic2015, "Starter", .bronze, 63, auctionable: false),
        card("b_kr_1", "De'Anthony", "Thomas", "KC", 13, .KR, .classic2015, "Starter", .bronze, 64, auctionable: false),
        card("b_pr_1", "Frankie", "Hammond", "KC", 85, .PR, .classic2015, "Starter", .bronze, 60, auctionable: false)
    ]

    public static let playerById: [String: PlayerTemplate] = Dictionary(uniqueKeysWithValues: players.map { ($0.id, $0) })

    public static func template(_ id: String) -> PlayerTemplate {
        playerById[id] ?? players[0]
    }
}
