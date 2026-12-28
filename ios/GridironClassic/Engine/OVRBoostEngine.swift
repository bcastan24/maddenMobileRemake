import Foundation

public struct ComputedLineupResult: Sendable {
    public let effectiveOvrBySlot: [LineupSlotKey: Int]
    public let activeBoosts: [(stat: StatKey, amount: Int, sourceName: String)]
    public let offenseOvr: Int
    public let defenseOvr: Int
    public let specialOvr: Int
    public let teamOvr: Int
}

public enum OVRBoostEngine {
    public static func compute(
        slots: [LineupSlotKey: PlayerInstance],
        templates: [String: PlayerTemplate] = SeedTeamsAndPlayers.playerById
    ) -> ComputedLineupResult {
        var teamBoosts: [StatKey: Int] = [:]
        var activeBoosts: [(stat: StatKey, amount: Int, sourceName: String)] = []

        for (_, inst) in slots {
            guard let tpl = templates[inst.templateId],
                  let stat = tpl.boostStat,
                  tpl.boostAmount > 0,
                  tpl.boostScope == .team else { continue }
            teamBoosts[stat, default: 0] += tpl.boostAmount
            activeBoosts.append((stat: stat, amount: tpl.boostAmount, sourceName: tpl.lastName))
        }

        var effectiveBySlot: [LineupSlotKey: Int] = [:]
        var offSum = 0, offCount = 0
        var defSum = 0, defCount = 0
        var stSum = 0, stCount = 0

        for key in LineupSlotKey.allCases {
            guard let inst = slots[key], let tpl = templates[inst.templateId] else {
                continue
            }
            // Weighted stat boost impact on OVR (matches MM15/MM16 boost scaling)
            var extraPts = 0.0
            for (stat, amt) in teamBoosts {
                let capped = min(99, tpl.stats[stat] + amt) - tpl.stats[stat]
                let weight: Double = (stat == .AWR || stat == .SPD || stat == .STR) ? 0.35 : 0.22
                extraPts += Double(max(0, capped)) * weight
            }
            let boosted = min(99, tpl.baseOvr + Int(extraPts.rounded()))
            effectiveBySlot[key] = boosted

            switch key.unit {
            case .offense:
                offSum += boosted; offCount += 1
            case .defense:
                defSum += boosted; defCount += 1
            case .specialTeams:
                stSum += boosted; stCount += 1
            }
        }

        let offOvr = offCount > 0 ? Int((Double(offSum) / Double(offCount)).rounded()) : 55
        let defOvr = defCount > 0 ? Int((Double(defSum) / Double(defCount)).rounded()) : 55
        let stOvr = stCount > 0 ? Int((Double(stSum) / Double(stCount)).rounded()) : 55
        let teamOvr = Int((Double(offOvr) * 0.45 + Double(defOvr) * 0.45 + Double(stOvr) * 0.10).rounded())

        return ComputedLineupResult(
            effectiveOvrBySlot: effectiveBySlot,
            activeBoosts: activeBoosts,
            offenseOvr: offOvr,
            defenseOvr: defOvr,
            specialOvr: stOvr,
            teamOvr: teamOvr
        )
    }

    public static func bestLineup(
        allPlayers: [PlayerInstance],
        templates: [String: PlayerTemplate] = SeedTeamsAndPlayers.playerById
    ) -> [LineupSlotKey: PlayerInstance] {
        // Eligible pool excludes cards currently listed on AH or locked in Sets
        let available = allPlayers
            .filter { $0.status == .roster || $0.status == .bench }
            .sorted {
                let a = templates[$0.templateId]?.baseOvr ?? 0
                let b = templates[$1.templateId]?.baseOvr ?? 0
                if a != b { return a > b }
                return $0.id.uuidString < $1.id.uuidString
            }

        var usedIds: Set<UUID> = []
        var result: [LineupSlotKey: PlayerInstance] = [:]

        // Primary slots first, then flex slots
        let orderedKeys: [LineupSlotKey] = [
            .QB, .HB, .WR1, .WR2, .TE, .OT1, .OT2, .OG1, .OG2, .C, .FB_FLEX, .WR_TE_FLEX,
            .DE1, .DE2, .DT1, .DT2, .OLB1, .OLB2, .MLB1, .CB1, .CB2, .FS, .SS, .MLB_FLEX, .NICKEL, .DIME,
            .K, .P, .KR, .PR
        ]

        for key in orderedKeys {
            if let match = available.first(where: { inst in
                guard !usedIds.contains(inst.id),
                      let tpl = templates[inst.templateId] else { return false }
                return key.accepts(tpl.position)
            }) {
                var updated = match
                updated.status = .roster
                result[key] = updated
                usedIds.insert(match.id)
            }
        }
        return result
    }
}
