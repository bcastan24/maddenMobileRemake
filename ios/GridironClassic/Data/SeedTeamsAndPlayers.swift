import Foundation

public enum SeedTeamsAndPlayers {
    // MARK: - All 32 NFL Franchises
    public static let teams: [NFLTeam] = [
        // AFC East
        NFLTeam(id: "BUF", city: "Buffalo", name: "Bills", abbr: "BUF", conference: .AFC, division: .east, primaryHex: 0x00338D, secondaryHex: 0xC60C30, stadiumName: "Highmark Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "MIA", city: "Miami", name: "Dolphins", abbr: "MIA", conference: .AFC, division: .east, primaryHex: 0x008E97, secondaryHex: 0xFC4C02, stadiumName: "Hard Rock Stadium", playbookStyle: "spread"),
        NFLTeam(id: "NE", city: "New England", name: "Patriots", abbr: "NE", conference: .AFC, division: .east, primaryHex: 0x002244, secondaryHex: 0xC60C30, stadiumName: "Gillette Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "NYJ", city: "New York", name: "Jets", abbr: "NYJ", conference: .AFC, division: .east, primaryHex: 0x125740, secondaryHex: 0xFFFFFF, stadiumName: "MetLife Stadium", playbookStyle: "balanced"),
        // AFC North
        NFLTeam(id: "BAL", city: "Baltimore", name: "Ravens", abbr: "BAL", conference: .AFC, division: .north, primaryHex: 0x241773, secondaryHex: 0x9E7C0C, stadiumName: "M&T Bank Stadium", playbookStyle: "power_run"),
        NFLTeam(id: "CIN", city: "Cincinnati", name: "Bengals", abbr: "CIN", conference: .AFC, division: .north, primaryHex: 0xFB4F14, secondaryHex: 0x000000, stadiumName: "Paycor Stadium", playbookStyle: "spread"),
        NFLTeam(id: "CLE", city: "Cleveland", name: "Browns", abbr: "CLE", conference: .AFC, division: .north, primaryHex: 0x311D00, secondaryHex: 0xFF3C00, stadiumName: "Huntington Bank Field", playbookStyle: "power_run"),
        NFLTeam(id: "PIT", city: "Pittsburgh", name: "Steelers", abbr: "PIT", conference: .AFC, division: .north, primaryHex: 0x101820, secondaryHex: 0xFFB612, stadiumName: "Acrisure Stadium", playbookStyle: "balanced"),
        // AFC South
        NFLTeam(id: "HOU", city: "Houston", name: "Texans", abbr: "HOU", conference: .AFC, division: .south, primaryHex: 0x03202F, secondaryHex: 0xA71930, stadiumName: "NRG Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "IND", city: "Indianapolis", name: "Colts", abbr: "IND", conference: .AFC, division: .south, primaryHex: 0x002C5F, secondaryHex: 0xA2AAAD, stadiumName: "Lucas Oil Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "JAX", city: "Jacksonville", name: "Jaguars", abbr: "JAX", conference: .AFC, division: .south, primaryHex: 0x006778, secondaryHex: 0xD7A22A, stadiumName: "EverBank Stadium", playbookStyle: "balanced"),
        NFLTeam(id: "TEN", city: "Tennessee", name: "Titans", abbr: "TEN", conference: .AFC, division: .south, primaryHex: 0x0C2340, secondaryHex: 0x4B92DB, stadiumName: "Nissan Stadium", playbookStyle: "power_run"),
        // AFC West
        NFLTeam(id: "DEN", city: "Denver", name: "Broncos", abbr: "DEN", conference: .AFC, division: .west, primaryHex: 0xFB4F14, secondaryHex: 0x002244, stadiumName: "Empower Field", playbookStyle: "balanced"),
        NFLTeam(id: "KC", city: "Kansas City", name: "Chiefs", abbr: "KC", conference: .AFC, division: .west, primaryHex: 0xE31837, secondaryHex: 0xFFB81C, stadiumName: "Arrowhead Stadium", playbookStyle: "spread"),
        NFLTeam(id: "LV", city: "Las Vegas", name: "Raiders", abbr: "LV", conference: .AFC, division: .west, primaryHex: 0x000000, secondaryHex: 0xA5ACAF, stadiumName: "Allegiant Stadium", playbookStyle: "vertical"),
        NFLTeam(id: "LAC", city: "Los Angeles", name: "Chargers", abbr: "LAC", conference: .AFC, division: .west, primaryHex: 0x0080C6, secondaryHex: 0xFFC20E, stadiumName: "SoFi Stadium", playbookStyle: "vertical"),
        // NFC East
        NFLTeam(id: "DAL", city: "Dallas", name: "Cowboys", abbr: "DAL", conference: .NFC, division: .east, primaryHex: 0x003594, secondaryHex: 0x869397, stadiumName: "AT&T Stadium", playbookStyle: "balanced"),
        NFLTeam(id: "NYG", city: "New York", name: "Giants", abbr: "NYG", conference: .NFC, division: .east, primaryHex: 0x0B2265, secondaryHex: 0xA71930, stadiumName: "MetLife Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "PHI", city: "Philadelphia", name: "Eagles", abbr: "PHI", conference: .NFC, division: .east, primaryHex: 0x004C54, secondaryHex: 0xA5ACAF, stadiumName: "Lincoln Financial Field", playbookStyle: "power_run"),
        NFLTeam(id: "WAS", city: "Washington", name: "Commanders", abbr: "WAS", conference: .NFC, division: .east, primaryHex: 0x5A1414, secondaryHex: 0xFFB612, stadiumName: "Northwest Stadium", playbookStyle: "spread"),
        // NFC North
        NFLTeam(id: "CHI", city: "Chicago", name: "Bears", abbr: "CHI", conference: .NFC, division: .north, primaryHex: 0x0B162A, secondaryHex: 0xC83803, stadiumName: "Soldier Field", playbookStyle: "power_run"),
        NFLTeam(id: "DET", city: "Detroit", name: "Lions", abbr: "DET", conference: .NFC, division: .north, primaryHex: 0x0076B6, secondaryHex: 0xB0B7BC, stadiumName: "Ford Field", playbookStyle: "balanced"),
        NFLTeam(id: "GB", city: "Green Bay", name: "Packers", abbr: "GB", conference: .NFC, division: .north, primaryHex: 0x203731, secondaryHex: 0xFFB612, stadiumName: "Lambeau Field", playbookStyle: "west_coast"),
        NFLTeam(id: "MIN", city: "Minnesota", name: "Vikings", abbr: "MIN", conference: .NFC, division: .north, primaryHex: 0x4F2683, secondaryHex: 0xFFC62F, stadiumName: "U.S. Bank Stadium", playbookStyle: "vertical"),
        // NFC South
        NFLTeam(id: "ATL", city: "Atlanta", name: "Falcons", abbr: "ATL", conference: .NFC, division: .south, primaryHex: 0xA71930, secondaryHex: 0x000000, stadiumName: "Mercedes-Benz Stadium", playbookStyle: "spread"),
        NFLTeam(id: "CAR", city: "Carolina", name: "Panthers", abbr: "CAR", conference: .NFC, division: .south, primaryHex: 0x0085CA, secondaryHex: 0x101820, stadiumName: "Bank of America Stadium", playbookStyle: "power_run"),
        NFLTeam(id: "NO", city: "New Orleans", name: "Saints", abbr: "NO", conference: .NFC, division: .south, primaryHex: 0xD3BC8D, secondaryHex: 0x101820, stadiumName: "Caesars Superdome", playbookStyle: "west_coast"),
        NFLTeam(id: "TB", city: "Tampa Bay", name: "Buccaneers", abbr: "TB", conference: .NFC, division: .south, primaryHex: 0xD50A0A, secondaryHex: 0x34302B, stadiumName: "Raymond James Stadium", playbookStyle: "vertical"),
        // NFC West
        NFLTeam(id: "ARI", city: "Arizona", name: "Cardinals", abbr: "ARI", conference: .NFC, division: .west, primaryHex: 0x97233F, secondaryHex: 0xFFB612, stadiumName: "State Farm Stadium", playbookStyle: "spread"),
        NFLTeam(id: "LAR", city: "Los Angeles", name: "Rams", abbr: "LAR", conference: .NFC, division: .west, primaryHex: 0x003594, secondaryHex: 0xFFA300, stadiumName: "SoFi Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "SF", city: "San Francisco", name: "49ers", abbr: "SF", conference: .NFC, division: .west, primaryHex: 0xAA0000, secondaryHex: 0xB3995D, stadiumName: "Levi's Stadium", playbookStyle: "west_coast"),
        NFLTeam(id: "SEA", city: "Seattle", name: "Seahawks", abbr: "SEA", conference: .NFC, division: .west, primaryHex: 0x002244, secondaryHex: 0x69BE28, stadiumName: "Lumen Field", playbookStyle: "power_run")
    ]

    public static func team(abbr: String) -> NFLTeam {
        teams.first(where: { $0.abbr == abbr }) ?? teams[0]
    }

    // Helper to build realistic 28-stat profiles from position + OVR + speed/power tilts
    private static func makeStats(
        pos: PlayerPosition,
        ovr: Int,
        spdDelta: Int = 0,
        strDelta: Int = 0
    ) -> PlayerStats {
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
        case .QB:
            s[.THP] = base + 3; s[.THA] = base + 2; s[.TAS] = base + 3; s[.TAM] = base + 1; s[.TAD] = base
        case .HB, .FB:
            s[.TRK] = base + 2 + strDelta; s[.ELU] = base + 1; s[.BCV] = base + 2; s[.CAT] = base - 4; s[.RBK] = pos == .FB ? base + 4 : 62
        case .WR:
            s[.CAT] = base + 3; s[.CIT] = base + 1; s[.RTE] = base + 2; s[.SPD] = base + 3 + spdDelta
        case .TE:
            s[.CAT] = base + 1; s[.CIT] = base + 2; s[.RTE] = base; s[.RBK] = base - 2; s[.STR] = base + 2
        case .OT, .OG, .C:
            s[.PBK] = base + 3; s[.RBK] = base + 3; s[.STR] = base + 4; s[.SPD] = max(55, base - 18)
        case .DE, .DT:
            s[.PWM] = base + 2; s[.FNM] = base; s[.BSH] = base + 3; s[.TAK] = base + 2; s[.STR] = base + 3
        case .OLB, .MLB:
            s[.TAK] = base + 3; s[.HTP] = base + 2; s[.BSH] = base + 1; s[.ZCV] = base - 3; s[.PWM] = base - 2
        case .CB, .S:
            s[.MCV] = pos == .CB ? base + 3 : base - 2; s[.ZCV] = base + 2; s[.PRS] = base; s[.TAK] = pos == .S ? base + 2 : base - 5; s[.SPD] = base + 3 + spdDelta
        case .K, .P:
            s[.KPW] = base + 3; s[.KAC] = base + 2; s[.SPD] = 62
        case .KR, .PR:
            s[.SPD] = base + 5 + spdDelta; s[.ELU] = base + 4; s[.AGI] = base + 4; s[.BCV] = base + 3; s[.CAT] = base + 1
        }
        return s
    }

    private static func card(
        _ id: String,
        _ first: String,
        _ last: String,
        _ team: String,
        _ pos: PlayerPosition,
        _ era: PlayerEra,
        _ program: String,
        _ tier: MMCardTier,
        _ ovr: Int,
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
        return PlayerTemplate(
            id: id,
            firstName: first,
            lastName: last,
            teamAbbr: team,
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
            stats: makeStats(pos: pos, ovr: ovr, spdDelta: spdDelta, strDelta: strDelta)
        )
    }

    // MARK: - Multi-Era NFL Player Pool
    public static let players: [PlayerTemplate] = [
        // =====================================================
        // 1. 2015–2016 MM15/MM16 MASTERS & ICONIC PROGRAM CARDS
        // =====================================================
        card("mm_obj_99", "Odell", "Beckham Jr.", "NYG", .WR, .classic2015, "Mobile Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 5, boostScope: .team, spdDelta: 4),
        card("dom_gronk_99", "Rob", "Gronkowski", "NE", .TE, .classic2015, "Domination", .master, 99, auctionable: false, boostStat: .STR, boostAmt: 5, boostScope: .team, strDelta: 5),
        card("gnt_lynch_99", "Marshawn", "Lynch", "SEA", .HB, .classic2015, "Gauntlet", .master, 99, auctionable: false, boostStat: .TRK, boostAmt: 3, boostScope: .team, strDelta: 4),
        card("sb_von_99", "Von", "Miller", "DEN", .OLB, .classic2015, "SB 50 MVP", .master, 99, auctionable: false, boostStat: .FNM, boostAmt: 2, boostScope: .team, spdDelta: 3),
        card("lvl_rice_99", "Jerry", "Rice", "SF", .WR, .retroLegend, "League Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 2, boostScope: .team),
        card("lvl_emmitt_99", "Emmitt", "Smith", "DAL", .HB, .retroLegend, "League Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 2, boostScope: .team),
        card("lvl_hester_99", "Devin", "Hester", "CHI", .KR, .retroLegend, "League Master", .master, 99, auctionable: false, boostStat: .AWR, boostAmt: 2, boostScope: .team, spdDelta: 5),

        // =====================================================
        // 2. RETRO LEGENDS & SPECIALIZED THEMED PROGRAMS
        // =====================================================
        card("uf_bo_99", "Bo", "Jackson", "LV", .HB, .themedProgram, "Ultimate Freeze", .master, 99, boostStat: .SPD, boostAmt: 2, boostScope: .team, spdDelta: 5, strDelta: 4),
        card("uf_strahan_97", "Michael", "Strahan", "NYG", .DE, .themedProgram, "Ultimate Freeze", .elite, 97, boostStat: .PWM, boostAmt: 2, boostScope: .team, strDelta: 3),
        card("mf_lewis_99", "Ray", "Lewis", "BAL", .MLB, .themedProgram, "Most Feared", .master, 99, boostStat: .TAK, boostAmt: 3, boostScope: .team, strDelta: 4),
        card("mf_ntl_98", "Night Train", "Lane", "DET", .CB, .themedProgram, "Most Feared", .elite, 98, boostStat: .STR, boostAmt: 2, boostScope: .team, strDelta: 4),
        card("mf_dawkins_97", "Brian", "Dawkins", "PHI", .S, .themedProgram, "Most Feared", .elite, 97, boostStat: .HTP, boostAmt: 3, boostScope: .team),
        card("fb_vick_96", "Michael", "Vick", "ATL", .QB, .themedProgram, "Flashback", .elite, 96, boostStat: .SPD, boostAmt: 2, boostScope: .team, spdDelta: 6),
        card("fb_cj2k_95", "Chris", "Johnson", "TEN", .HB, .themedProgram, "Flashback", .elite, 95, boostStat: .SPD, boostAmt: 2, boostScope: .team, spdDelta: 6),
        card("fb_peppers_95", "Julius", "Peppers", "CAR", .DE, .themedProgram, "Flashback", .elite, 95, boostStat: .ACC, boostAmt: 2, boostScope: .team),
        card("ul_barry_99", "Barry", "Sanders", "DET", .HB, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 4),
        card("ul_moss_99", "Randy", "Moss", "MIN", .WR, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 5),
        card("ul_lt_99", "Lawrence", "Taylor", "NYG", .OLB, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 3, strDelta: 3),
        card("ul_deion_99", "Deion", "Sanders", "DAL", .CB, .retroLegend, "Ultimate Legend", .master, 99, spdDelta: 5),
        card("ul_peyton_98", "Peyton", "Manning", "IND", .QB, .retroLegend, "Ultimate Legend", .elite, 98, spdDelta: -6),
        card("ul_payton_98", "Walter", "Payton", "CHI", .HB, .retroLegend, "Ultimate Legend", .elite, 98),
        card("ul_reed_98", "Ed", "Reed", "BAL", .S, .retroLegend, "Ultimate Legend", .elite, 98, spdDelta: 2),
        card("ul_ogden_97", "Jonathan", "Ogden", "BAL", .OT, .retroLegend, "Ultimate Legend", .elite, 97, strDelta: 4),
        card("ul_allen_97", "Larry", "Allen", "DAL", .OG, .retroLegend, "Ultimate Legend", .elite, 97, strDelta: 5),
        card("ul_kelce_96", "Jason", "Kelce", "PHI", .C, .retroLegend, "Ultimate Legend", .elite, 96),
        card("ul_vinatieri_96", "Adam", "Vinatieri", "NE", .K, .retroLegend, "Ultimate Legend", .elite, 96),
        card("ul_guy_95", "Ray", "Guy", "LV", .P, .retroLegend, "Ultimate Legend", .elite, 95),
        card("ch_bush_93", "Reggie", "Bush", "NO", .HB, .themedProgram, "Campus Hero", .elite, 93, spdDelta: 4),
        card("cw_mays_92", "Taylor", "Mays", "CIN", .S, .themedProgram, "Combine Warrior", .elite, 92, spdDelta: 4),

        // =====================================================
        // 3. 2025–2026 TODAY'S NFL STARS
        // =====================================================
        card("cur_mahomes_97", "Patrick", "Mahomes", "KC", .QB, .current2026, "Team MVP", .elite, 97),
        card("cur_allen_97", "Josh", "Allen", "BUF", .QB, .current2026, "Base Elite", .elite, 97, strDelta: 3),
        card("cur_lamar_96", "Lamar", "Jackson", "BAL", .QB, .current2026, "Base Elite", .elite, 96, spdDelta: 6),
        card("cur_burrow_94", "Joe", "Burrow", "CIN", .QB, .current2026, "Base Elite", .elite, 94),
        card("cur_daniels_91", "Jayden", "Daniels", "WAS", .QB, .current2026, "TOTW", .elite, 91, spdDelta: 4),
        card("cur_saquon_97", "Saquon", "Barkley", "PHI", .HB, .current2026, "Team MVP", .elite, 97, spdDelta: 3),
        card("cur_henry_96", "Derrick", "Henry", "BAL", .HB, .current2026, "Base Elite", .elite, 96, strDelta: 5),
        card("cur_bijan_93", "Bijan", "Robinson", "ATL", .HB, .current2026, "Base Elite", .elite, 93),
        card("cur_gibbs_92", "Jahmyr", "Gibbs", "DET", .HB, .current2026, "TOTW", .elite, 92, spdDelta: 4),
        card("cur_juszczyk_88", "Kyle", "Juszczyk", "SF", .FB, .current2026, "Base Elite", .elite, 88),
        card("cur_jj_97", "Justin", "Jefferson", "MIN", .WR, .current2026, "Base Elite", .elite, 97, spdDelta: 2),
        card("cur_chase_96", "Ja'Marr", "Chase", "CIN", .WR, .current2026, "Team MVP", .elite, 96, spdDelta: 3),
        card("cur_lamb_94", "CeeDee", "Lamb", "DAL", .WR, .current2026, "Base Elite", .elite, 94),
        card("cur_hill_94", "Tyreek", "Hill", "MIA", .WR, .current2026, "Base Elite", .elite, 94, spdDelta: 6),
        card("cur_arsb_93", "Amon-Ra", "St. Brown", "DET", .WR, .current2026, "Base Elite", .elite, 93),
        card("cur_kelce_94", "Travis", "Kelce", "KC", .TE, .current2026, "Base Elite", .elite, 94),
        card("cur_kittle_93", "George", "Kittle", "SF", .TE, .current2026, "Base Elite", .elite, 93, strDelta: 3),
        card("cur_bowers_91", "Brock", "Bowers", "LV", .TE, .current2026, "TOTW", .elite, 91),
        card("cur_sewell_95", "Penei", "Sewell", "DET", .OT, .current2026, "Base Elite", .elite, 95),
        card("cur_twilliams_95", "Trent", "Williams", "SF", .OT, .current2026, "Base Elite", .elite, 95, strDelta: 3),
        card("cur_lane_93", "Lane", "Johnson", "PHI", .OT, .current2026, "Base Elite", .elite, 93),
        card("cur_wirfs_92", "Tristan", "Wirfs", "TB", .OT, .current2026, "Base Elite", .elite, 92),
        card("cur_martin_93", "Zack", "Martin", "DAL", .OG, .current2026, "Base Elite", .elite, 93),
        card("cur_lindstrom_91", "Chris", "Lindstrom", "ATL", .OG, .current2026, "Base Elite", .elite, 91),
        card("cur_thuney_90", "Joe", "Thuney", "KC", .OG, .current2026, "Base Elite", .elite, 90),
        card("cur_humphrey_94", "Creed", "Humphrey", "KC", .C, .current2026, "Base Elite", .elite, 94),
        card("cur_ragnow_91", "Frank", "Ragnow", "DET", .C, .current2026, "Base Elite", .elite, 91),
        card("cur_garrett_97", "Myles", "Garrett", "CLE", .DE, .current2026, "Team MVP", .elite, 97, strDelta: 3),
        card("cur_bosa_95", "Nick", "Bosa", "SF", .DE, .current2026, "Base Elite", .elite, 95),
        card("cur_hutch_92", "Aidan", "Hutchinson", "DET", .DE, .current2026, "TOTW", .elite, 92),
        card("cur_parsons_96", "Micah", "Parsons", "DAL", .OLB, .current2026, "Base Elite", .elite, 96, spdDelta: 4),
        card("cur_watt_96", "T.J.", "Watt", "PIT", .OLB, .current2026, "Base Elite", .elite, 96),
        card("cur_jones_95", "Chris", "Jones", "KC", .DT, .current2026, "Base Elite", .elite, 95),
        card("cur_lawrence_94", "Dexter", "Lawrence", "NYG", .DT, .current2026, "Base Elite", .elite, 94, strDelta: 4),
        card("cur_qwill_91", "Quinnen", "Williams", "NYJ", .DT, .current2026, "Base Elite", .elite, 91),
        card("cur_warner_96", "Fred", "Warner", "SF", .MLB, .current2026, "Base Elite", .elite, 96),
        card("cur_roquan_93", "Roquan", "Smith", "BAL", .MLB, .current2026, "Base Elite", .elite, 93),
        card("cur_ps2_96", "Patrick", "Surtain II", "DEN", .CB, .current2026, "Team MVP", .elite, 96),
        card("cur_sauce_95", "Sauce", "Gardner", "NYJ", .CB, .current2026, "Base Elite", .elite, 95),
        card("cur_stingley_92", "Derek", "Stingley Jr.", "HOU", .CB, .current2026, "TOTW", .elite, 92),
        card("cur_hamilton_94", "Kyle", "Hamilton", "BAL", .S, .current2026, "Base Elite", .elite, 94),
        card("cur_winfield_93", "Antoine", "Winfield Jr.", "TB", .S, .current2026, "Base Elite", .elite, 93),
        card("cur_bates_91", "Jessie", "Bates III", "ATL", .S, .current2026, "Base Elite", .elite, 91),
        card("cur_aubrey_93", "Brandon", "Aubrey", "DAL", .K, .current2026, "TOTW", .elite, 93),
        card("cur_tucker_91", "Justin", "Tucker", "BAL", .K, .current2026, "Base Elite", .elite, 91),
        card("cur_fox_90", "Jack", "Fox", "DET", .P, .current2026, "Base Elite", .elite, 90),
        card("cur_shaheed_90", "Rashid", "Shaheed", "NO", .KR, .current2026, "TOTW", .elite, 90, spdDelta: 5),
        card("cur_duvernay_88", "Devin", "Duvernay", "JAX", .PR, .current2026, "Base Elite", .elite, 88, spdDelta: 3),

        // =====================================================
        // 4. 2015–2016 ERA CLASSICS + GOLD/SILVER/BRONZE DEPTH
        // =====================================================
        card("cl16_cam_96", "Cam", "Newton", "CAR", .QB, .classic2015, "NFL Honors", .elite, 96, strDelta: 3),
        card("cl16_brady_90", "Tom", "Brady", "NE", .QB, .classic2015, "Base Elite", .elite, 90, spdDelta: -6),
        card("cl16_rodgers_95", "Aaron", "Rodgers", "GB", .QB, .classic2015, "RTTP", .elite, 95),
        card("cl16_ap_94", "Adrian", "Peterson", "MIN", .HB, .classic2015, "Base Elite", .elite, 94, strDelta: 2),
        card("cl16_ivory_83", "Chris", "Ivory", "NYJ", .HB, .classic2015, "TOTW", .gold, 83),
        card("cl16_morris_83", "Alfred", "Morris", "WAS", .HB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_ab_96", "Antonio", "Brown", "PIT", .WR, .classic2015, "TOTY", .elite, 96),
        card("cl16_julio_95", "Julio", "Jones", "ATL", .WR, .classic2015, "Base Elite", .elite, 95),
        card("cl16_marshall_86", "Brandon", "Marshall", "NYJ", .WR, .classic2015, "Base Elite", .elite, 86),
        card("cl16_kuechly_96", "Luke", "Kuechly", "CAR", .MLB, .classic2015, "TOTY", .elite, 96),
        card("cl16_kam_96", "Kam", "Chancellor", "SEA", .S, .classic2015, "TOTY", .elite, 96, strDelta: 3),
        card("cl16_sherman_95", "Richard", "Sherman", "SEA", .CB, .classic2015, "Base Elite", .elite, 95),
        card("cl16_jjwatt_98", "J.J.", "Watt", "HOU", .DE, .classic2015, "NFL Honors", .elite, 98, strDelta: 4),
        card("cl16_patpete_94", "Patrick", "Peterson", "ARI", .CB, .classic2015, "Base Elite", .elite, 94),
        card("cl16_norman_93", "Josh", "Norman", "CAR", .CB, .classic2015, "RTTP", .elite, 93),
        card("cl16_rucker_86", "Frostee", "Rucker", "ARI", .DE, .classic2015, "Base Elite", .elite, 86),
        card("cl16_dumervil_83", "Elvis", "Dumervil", "BAL", .OLB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_alonso_82", "Kiko", "Alonso", "PHI", .MLB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_barwin_82", "Connor", "Barwin", "PHI", .OLB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_mcphee_83", "Pernell", "McPhee", "CHI", .OLB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_smith_83", "Jimmy", "Smith", "BAL", .CB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_grimes_83", "Brent", "Grimes", "MIA", .CB, .classic2015, "Base Gold", .gold, 83),
        card("cl16_mathis_82", "Rashean", "Mathis", "DET", .CB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_slay_82", "Darius", "Slay", "DET", .CB, .classic2015, "Base Gold", .gold, 82),
        card("cl16_allen_83", "Nate", "Allen", "LV", .S, .classic2015, "Base Gold", .gold, 83),
        card("cl16_stewart_82", "Darian", "Stewart", "DEN", .S, .classic2015, "Base Gold", .gold, 82),
        card("cl16_williams_84", "Dan", "Williams", "LV", .DT, .classic2015, "Base Gold", .gold, 84),
        card("cl16_knighton_83", "Terrance", "Knighton", "WAS", .DT, .classic2015, "Base Gold", .gold, 83),
        card("cl16_daniels_83", "Mike", "Daniels", "GB", .DE, .classic2015, "Base Gold", .gold, 83),

        // Gold, Silver & Bronze Depth (for packs, starter squads, and sets)
        card("g_qb_stroud_84", "C.J.", "Stroud", "HOU", .QB, .current2026, "Base Gold", .gold, 84),
        card("g_qb_purdy_82", "Brock", "Purdy", "SF", .QB, .current2026, "Base Gold", .gold, 82),
        card("g_hb_kyren_82", "Kyren", "Williams", "LAR", .HB, .current2026, "Base Gold", .gold, 82),
        card("g_fb_ingold_80", "Alec", "Ingold", "MIA", .FB, .current2026, "Base Gold", .gold, 80),
        card("g_wr_puka_84", "Puka", "Nacua", "LAR", .WR, .current2026, "Base Gold", .gold, 84),
        card("g_wr_wilson_83", "Garrett", "Wilson", "NYJ", .WR, .current2026, "Base Gold", .gold, 83),
        card("g_te_laporta_84", "Sam", "LaPorta", "DET", .TE, .current2026, "Base Gold", .gold, 84),
        card("g_ot_alt_82", "Joe", "Alt", "LAC", .OT, .current2026, "Base Gold", .gold, 82),
        card("g_ot_darrisaw_83", "Christian", "Darrisaw", "MIN", .OT, .current2026, "Base Gold", .gold, 83),
        card("g_og_nelson_84", "Quenton", "Nelson", "IND", .OG, .current2026, "Base Gold", .gold, 84),
        card("g_og_bitonio_82", "Joel", "Bitonio", "CLE", .OG, .current2026, "Base Gold", .gold, 82),
        card("g_c_linderbaum_83", "Tyler", "Linderbaum", "BAL", .C, .current2026, "Base Gold", .gold, 83),
        card("g_k_butker_83", "Harrison", "Butker", "KC", .K, .current2026, "Base Gold", .gold, 83),
        card("g_p_dickson_81", "Michael", "Dickson", "SEA", .P, .current2026, "Base Gold", .gold, 81),
        card("g_kr_turpin_82", "KaVontae", "Turpin", "DAL", .KR, .current2026, "Base Gold", .gold, 82, spdDelta: 4),
        card("g_pr_marcus_80", "Marcus", "Jones", "NE", .PR, .current2026, "Base Gold", .gold, 80, spdDelta: 3),

        // Silver Tier
        card("s_qb_1", "Geno", "Smith", "SEA", .QB, .current2026, "Base Silver", .silver, 74),
        card("s_hb_1", "Rhamondre", "Stevenson", "NE", .HB, .current2026, "Base Silver", .silver, 74),
        card("s_fb_1", "Patrick", "Ricard", "BAL", .FB, .current2026, "Base Silver", .silver, 73),
        card("s_wr_1", "Jakobi", "Meyers", "LV", .WR, .current2026, "Base Silver", .silver, 74),
        card("s_wr_2", "Brenton", "Bersin", "CAR", .WR, .classic2015, "Base Silver", .silver, 68),
        card("s_te_1", "Cole", "Kmet", "CHI", .TE, .current2026, "Base Silver", .silver, 73),
        card("s_ot_1", "Dawand", "Jones", "CLE", .OT, .current2026, "Base Silver", .silver, 72),
        card("s_og_1", "Jeff", "Linkenbach", "IND", .OG, .classic2015, "Base Silver", .silver, 69),
        card("s_c_1", "Lloyd", "Cushenberry", "TEN", .C, .current2026, "Base Silver", .silver, 72),
        card("s_de_1", "Josh", "Sweat", "PHI", .DE, .current2026, "Base Silver", .silver, 74),
        card("s_dt_1", "B.J.", "Hill", "CIN", .DT, .current2026, "Base Silver", .silver, 73),
        card("s_olb_1", "Boye", "Mafe", "SEA", .OLB, .current2026, "Base Silver", .silver, 73),
        card("s_mlb_1", "Ernest", "Jones", "SEA", .MLB, .current2026, "Base Silver", .silver, 74),
        card("s_cb_1", "Trae", "Waynes", "MIN", .CB, .classic2015, "Base Silver", .silver, 72),
        card("s_s_1", "Julian", "Love", "SEA", .S, .current2026, "Base Silver", .silver, 74),
        card("s_k_1", "Jake", "Elliott", "PHI", .K, .current2026, "Base Silver", .silver, 73),
        card("s_p_1", "Tommy", "Townsend", "HOU", .P, .current2026, "Base Silver", .silver, 72),
        card("s_kr_1", "Keisean", "Nixon", "GB", .KR, .current2026, "Base Silver", .silver, 73),
        card("s_pr_1", "Kalif", "Raymond", "DET", .PR, .current2026, "Base Silver", .silver, 72),

        // Bronze Starter Tier (all 18 positions)
        card("b_qb_1", "Chase", "Daniel", "KC", .QB, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_hb_1", "Knile", "Davis", "KC", .HB, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_fb_1", "Anthony", "Sherman", "KC", .FB, .classic2015, "Starter", .bronze, 60, auctionable: false),
        card("b_wr_1", "Albert", "Wilson", "KC", .WR, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_wr_2", "Chris", "Conley", "KC", .WR, .classic2015, "Starter", .bronze, 60, auctionable: false),
        card("b_te_1", "Demetrius", "Harris", "KC", .TE, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_ot_1", "Mitchell", "Van Dyk", "PIT", .OT, .classic2015, "Starter", .bronze, 60),
        card("b_og_1", "Zach", "Fulton", "KC", .OG, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_c_1", "Mitch", "Morse", "KC", .C, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_de_1", "Mike", "Catapano", "KC", .DE, .classic2015, "Starter", .bronze, 60, auctionable: false),
        card("b_dt_1", "Jaye", "Howard", "KC", .DT, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_olb_1", "Dee", "Ford", "KC", .OLB, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_mlb_1", "Josh", "Mauga", "KC", .MLB, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_cb_1", "Phillip", "Gaines", "KC", .CB, .classic2015, "Starter", .bronze, 61, auctionable: false),
        card("b_s_1", "Ron", "Parker", "KC", .S, .classic2015, "Starter", .bronze, 62, auctionable: false),
        card("b_k_1", "Cairo", "Santos", "KC", .K, .classic2015, "Starter", .bronze, 63, auctionable: false),
        card("b_p_1", "Dustin", "Colquitt", "KC", .P, .classic2015, "Starter", .bronze, 63, auctionable: false),
        card("b_kr_1", "De'Anthony", "Thomas", "KC", .KR, .classic2015, "Starter", .bronze, 64, auctionable: false),
        card("b_pr_1", "Frankie", "Hammond", "KC", .PR, .classic2015, "Starter", .bronze, 60, auctionable: false)
    ]

    public static let playerById: [String: PlayerTemplate] = Dictionary(uniqueKeysWithValues: players.map { ($0.id, $0) })

    public static func template(_ id: String) -> PlayerTemplate {
        playerById[id] ?? players[0]
    }
}
