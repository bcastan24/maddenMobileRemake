import Foundation
import Combine

public enum SimPhase: Equatable, Sendable {
    case playbook
    case preSnap
    case liveQB
    case ballInAir
    case liveRunner
    case kickingAim
    case kickingPower
    case playOver(message: String)
    case gameEnded(won: Bool)
}

public enum SkillMoveType: String, CaseIterable, Sendable {
    case truck = "TRUCK"
    case jukeLeft = "JUKE L"
    case jukeRight = "JUKE R"
    case spin = "SPIN"
    case hurdle = "HURDLE"
    case stiffArm = "STIFF ARM"
}

public struct SimPlayerNodeState: Identifiable, Sendable {
    public let id: String
    public let role: String // QB, HB, WR1, WR2, TE, OL1..5, DL1..4, LB1..3, CB1..2, S1..2
    public let isOffense: Bool
    public var x: Double // -26.6 .. +26.6 yards (field width)
    public var y: Double // 0 .. 100 yards (own goal = 0, opp goal = 100)
    public var vx: Double = 0
    public var vy: Double = 0
    public var speedStat: Double
    public var tackleOrEluStat: Double
    public var hasBall: Bool = false
    public var isOpen: Bool = false
    public var routeWaypoints: [RoutePoint] = []
    public var waypointIndex: Int = 0
}

public struct SimBallState: Sendable {
    public var x: Double = 0
    public var y: Double = 25
    public var z: Double = 1.2
    public var startX: Double = 0
    public var startY: Double = 25
    public var targetX: Double = 0
    public var targetY: Double = 35
    public var flightProgress: Double = 0
    public var flightDuration: Double = 0.65
    public var isLob: Bool = false
    public var targetPlayerId: String?
}

public enum SimMatchMode: Sendable {
    case liveEvent(LiveEvent)
    case h2hDrive(H2HMatch)
    case seasonGame(SeasonGame)
    case lvlDrive(LeagueTournament)
}

@MainActor
public final class FootballSimEngine: ObservableObject {
    @Published public var phase: SimPhase = .playbook
    @Published public var players: [SimPlayerNodeState] = []
    @Published public var ball: SimBallState = SimBallState()

    @Published public var userScore: Int = 0
    @Published public var cpuScore: Int = 0
    @Published public var quarter: Int = 1
    @Published public var clockSeconds: Int = 90
    @Published public var playClock: Int = 25
    @Published public var ballYardline: Int = 25
    @Published public var down: Int = 1
    @Published public var yardsToGo: Int = 10

    @Published public var selectedPlay: PlayDefinition?
    @Published public var isPlayFlipped: Bool = false
    @Published public var wasCounteredThisPlay: Bool = false
    @Published public var playFilm: [PlayLogEntry] = []

    // Drill & Kick Meters
    @Published public var drillAttempt: Int = 1
    @Published public var drillMaxAttempts: Int = 4
    @Published public var drillProgressYards: Int = 0
    @Published public var drillCompletions: Int = 0
    @Published public var kickPower: Double = 0.0
    @Published public var kickAimOffset: Double = 0.0 // -1..+1, 0 = dead center

    // Input state
    public var stickVector: CGPoint = .zero
    public var autoSprint: Bool = true
    public var userTeam: NFLTeam
    public var cpuTeam: NFLTeam
    public let mode: SimMatchMode
    private let counteredPlayIds: Set<String>
    private let offenseOvr: Int
    private let defenseOvr: Int

    private var timer: Timer?
    private var elapsedInPlay: Double = 0
    private var skillCooldown: Double = 0
    private var kickDirection: Double = 1.0
    private var drillPassingYards: Int = 0
    private var drillRushingYards: Int = 0

    public init(
        mode: SimMatchMode,
        userTeam: NFLTeam,
        cpuTeam: NFLTeam,
        offenseOvr: Int,
        defenseOvr: Int,
        counteredPlayIds: Set<String> = []
    ) {
        self.mode = mode
        self.userTeam = userTeam
        self.cpuTeam = cpuTeam
        self.offenseOvr = offenseOvr
        self.defenseOvr = defenseOvr
        self.counteredPlayIds = counteredPlayIds

        switch mode {
        case .liveEvent(let ev):
            self.quarter = 4
            self.clockSeconds = ev.challengeType == .comeback ? 60 : 90
            self.ballYardline = ev.challengeType == .comeback ? 65 : (ev.challengeType == .fgDrill ? 72 : 30)
            self.userScore = ev.challengeType == .comeback ? 14 : 0
            self.cpuScore = ev.challengeType == .comeback ? 20 : 0
            self.drillMaxAttempts = ev.challengeType == .fgDrill ? 2 : 4
        case .h2hDrive, .lvlDrive:
            self.quarter = 1
            self.clockSeconds = 120
            self.ballYardline = 25
        case .seasonGame(let sg):
            self.userScore = sg.userScore
            self.cpuScore = sg.cpuScore
            self.quarter = sg.quarter
            self.clockSeconds = sg.clockSeconds
            self.ballYardline = sg.ballYardline
            self.down = sg.down
            self.yardsToGo = sg.yardsToGo
            self.playFilm = sg.playFilm
        }

        setupFormation(play: SeedCatalogs.plays[0])
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - Play Selection & Pre-Snap
    public func selectPlay(_ play: PlayDefinition) {
        selectedPlay = play
        isPlayFlipped = false
        wasCounteredThisPlay = false
        setupFormation(play: play)

        if play.id == "play_fg" {
            kickPower = 0
            kickAimOffset = 0
            phase = .kickingAim
            startLoop()
        } else if play.id == "play_punt" {
            let newYard = max(20, 100 - min(90, ballYardline + 42))
            recordPlay(name: "Punt", yards: 42, countered: false, summary: "42 yd punt pinned at the \(newYard)")
            simulateCpuPossessionOrEndDrive()
        } else {
            phase = .preSnap
        }
    }

    public func flipPlay() {
        guard phase == .preSnap else { return }
        isPlayFlipped.toggle()
        if let play = selectedPlay {
            setupFormation(play: play)
        }
    }

    public func audibleTo(_ play: PlayDefinition) {
        guard phase == .preSnap else { return }
        selectedPlay = play
        setupFormation(play: play)
    }

    public func snapBall() {
        guard phase == .preSnap, let play = selectedPlay else { return }
        elapsedInPlay = 0
        wasCounteredThisPlay = play.isCounterable && counteredPlayIds.contains(play.id)

        if play.category == .run {
            // Handoff to HB
            for i in players.indices {
                players[i].hasBall = (players[i].role == "HB")
            }
            phase = .liveRunner
        } else {
            phase = .liveQB
        }
        startLoop()
    }

    // MARK: - Touch Controls
    public func throwPass(toRole role: String, isLob: Bool, leadOffset: CGPoint = .zero) {
        guard phase == .liveQB,
              let qb = players.first(where: { $0.role == "QB" }),
              let target = players.first(where: { $0.role == role }) else { return }

        let leadX = max(-6.0, min(6.0, Double(leadOffset.x) * 0.08))
        let leadY = max(-2.0, min(8.0, Double(-leadOffset.y) * 0.08))
        let timeLead = isLob ? 0.85 : 0.45

        ball = SimBallState(
            x: qb.x,
            y: qb.y,
            z: 2.0,
            startX: qb.x,
            startY: qb.y,
            targetX: max(-24, min(24, target.x + target.vx * timeLead + leadX)),
            targetY: min(108, target.y + target.vy * timeLead + leadY),
            flightProgress: 0,
            flightDuration: isLob ? 0.90 : 0.48,
            isLob: isLob,
            targetPlayerId: target.id
        )
        for i in players.indices { players[i].hasBall = false }
        phase = .ballInAir
    }

    public func triggerSkillMove(_ move: SkillMoveType) {
        guard phase == .liveRunner || phase == .liveQB, skillCooldown <= 0 else { return }
        skillCooldown = 0.75
        guard let idx = players.firstIndex(where: { $0.hasBall }) else { return }

        switch move {
        case .jukeLeft:
            players[idx].x = max(-25, players[idx].x - 2.6)
        case .jukeRight:
            players[idx].x = min(25, players[idx].x + 2.6)
        case .spin, .hurdle:
            players[idx].y = min(102, players[idx].y + 2.4)
        case .truck, .stiffArm:
            players[idx].y = min(102, players[idx].y + 1.8)
        }
    }

    public func advanceKickPhase() {
        switch phase {
        case .kickingAim:
            phase = .kickingPower
        case .kickingPower:
            stopLoop()
            let distanceYds = (100 - ballYardline) + 17
            let accuracyWindow = abs(kickAimOffset) < 0.32
            let enoughPower = kickPower >= min(0.92, Double(distanceYds) / 68.0)
            let good = accuracyWindow && enoughPower
            if good {
                userScore += 3
                recordPlay(name: "Field Goal", yards: distanceYds, countered: false, summary: "\(distanceYds) yd FG is GOOD!")
            } else {
                recordPlay(name: "Field Goal", yards: 0, countered: false, summary: "\(distanceYds) yd FG MISSED!")
            }
            finishSpecialDrillOrPossession(fgGood: good)
        default:
            break
        }
    }

    // MARK: - 60Hz Fixed Timestep Loop
    private func startLoop() {
        timer?.invalidate()
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.step(dt: 1.0 / 60.0)
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    public func stopLoop() {
        timer?.invalidate()
        timer = nil
    }

    private func step(dt: Double) {
        if skillCooldown > 0 { skillCooldown = max(0, skillCooldown - dt) }

        switch phase {
        case .kickingAim:
            kickAimOffset += kickDirection * dt * 2.1
            if kickAimOffset >= 1.0 { kickAimOffset = 1.0; kickDirection = -1.0 }
            if kickAimOffset <= -1.0 { kickAimOffset = -1.0; kickDirection = 1.0 }
            return
        case .kickingPower:
            kickPower += dt * 1.45
            if kickPower >= 1.0 {
                kickPower = 1.0
                advanceKickPhase()
            }
            return
        case .liveQB, .ballInAir, .liveRunner:
            break
        default:
            return
        }

        elapsedInPlay += dt
        if Int(elapsedInPlay * 60) % 60 == 0 && clockSeconds > 0 {
            clockSeconds = max(0, clockSeconds - 1)
        }

        let flipSign = isPlayFlipped ? -1.0 : 1.0

        // 1. Move Offense & Routes
        for i in players.indices {
            if players[i].hasBall {
                let speed = 5.8 + (players[i].speedStat - 70.0) * 0.065 + (autoSprint ? 1.1 : 0)
                let dx = Double(stickVector.x) * speed
                let dy = Double(-stickVector.y) * speed
                players[i].vx = dx
                players[i].vy = dy
                players[i].x = max(-26.5, min(26.5, players[i].x + dx * dt))
                players[i].y = max(1.0, min(104.0, players[i].y + dy * dt))
                ball.x = players[i].x
                ball.y = players[i].y
                ball.z = 1.2
            } else if players[i].isOffense && !players[i].routeWaypoints.isEmpty {
                let wpIdx = players[i].waypointIndex
                if wpIdx < players[i].routeWaypoints.count {
                    let wp = players[i].routeWaypoints[wpIdx]
                    let targetX = max(-24, min(24, players[i].x + wp.dx * flipSign * dt * 0.9))
                    let targetY = min(102, Double(ballYardline) + wp.dy)
                    let dx = targetX - players[i].x
                    let dy = targetY - players[i].y
                    let dist = hypot(dx, dy)
                    let speed = 6.2 + (players[i].speedStat - 70.0) * 0.06
                    if dist < 0.7 {
                        players[i].waypointIndex += 1
                    } else {
                        players[i].vx = (dx / dist) * speed
                        players[i].vy = (dy / dist) * speed
                        players[i].x += players[i].vx * dt
                        players[i].y += players[i].vy * dt
                    }
                }
            } else if !players[i].isOffense {
                // Defensive Pursuit / Pass Rush
                let carrier = players.first(where: { $0.hasBall })
                let targetX: Double
                let targetY: Double
                if phase == .liveRunner, let c = carrier {
                    targetX = c.x
                    targetY = c.y
                } else if players[i].role.hasPrefix("DL") || players[i].role.hasPrefix("LB"), let qb = players.first(where: { $0.role == "QB" }) {
                    // Countered plays give defenders turbo rush!
                    targetX = qb.x
                    targetY = qb.y
                } else {
                    // Zone / Man shadow near receivers
                    let shadowRole = players[i].role == "CB1" ? "WR1" : (players[i].role == "CB2" ? "WR2" : "TE")
                    if let wr = players.first(where: { $0.role == shadowRole }) {
                        targetX = wr.x
                        targetY = wr.y + 1.8
                    } else {
                        targetX = players[i].x
                        targetY = players[i].y
                    }
                }
                let dx = targetX - players[i].x
                let dy = targetY - players[i].y
                let dist = max(0.01, hypot(dx, dy))
                let rushBoost = wasCounteredThisPlay ? 3.8 : 0.0
                let passProSlowdown = (phase == .liveQB && (players[i].role.hasPrefix("DL")) && elapsedInPlay < (wasCounteredThisPlay ? 0.4 : 2.6)) ? 0.25 : 1.0
                let speed = (5.3 + (players[i].speedStat - 70.0) * 0.055 + rushBoost) * passProSlowdown
                players[i].vx = (dx / dist) * speed
                players[i].vy = (dy / dist) * speed
                players[i].x += players[i].vx * dt
                players[i].y += players[i].vy * dt
            }
        }

        // Update Open Receiver indicator
        for i in players.indices where players[i].isOffense && ["WR1", "WR2", "TE", "HB"].contains(players[i].role) {
            let nearestDef = players.filter { !$0.isOffense }.map { hypot($0.x - players[i].x, $0.y - players[i].y) }.min() ?? 99
            players[i].isOpen = nearestDef > 2.6
        }

        // 2. Ball Flight Resolution
        if phase == .ballInAir {
            ball.flightProgress += dt / ball.flightDuration
            let p = min(1.0, ball.flightProgress)
            ball.x = ball.startX + (ball.targetX - ball.startX) * p
            ball.y = ball.startY + (ball.targetY - ball.startY) * p
            let arcHeight = ball.isLob ? 7.5 : 3.0
            ball.z = 1.5 + sin(p * .pi) * arcHeight

            if p >= 1.0 {
                resolvePassArrival()
            }
            return
        }

        // 3. Touchdown / Out-of-bounds / Tackle Checks
        if let carrier = players.first(where: { $0.hasBall }) {
            if carrier.y >= 100.0 {
                let gained = Int(carrier.y) - ballYardline
                endPlay(yardsGained: max(1, gained), touchdown: true, turnover: false, reason: "TOUCHDOWN!")
                return
            }
            if abs(carrier.x) >= 26.2 {
                let gained = Int(carrier.y.rounded()) - ballYardline
                endPlay(yardsGained: gained, touchdown: false, turnover: false, reason: "Out of bounds (\(gained) yds)")
                return
            }

            // Tackle check
            for def in players where !def.isOffense {
                let d = hypot(def.x - carrier.x, def.y - carrier.y)
                if d < 1.25 {
                    let breakChance = skillCooldown > 0.35 ? 0.45 : 0.08
                    if Double.random(in: 0...1) > breakChance {
                        let gained = Int(carrier.y.rounded()) - ballYardline
                        let reason = gained < 0 ? (wasCounteredThisPlay ? "100% COUNTERED! Sacked for \(gained) yds" : "Tackled for loss (\(gained) yds)") : "Tackled (+\(gained) yds)"
                        endPlay(yardsGained: gained, touchdown: false, turnover: false, reason: reason)
                        return
                    }
                }
            }
        }
    }

    private func resolvePassArrival() {
        guard let targetId = ball.targetPlayerId,
              let idx = players.firstIndex(where: { $0.id == targetId }) else {
            endPlay(yardsGained: 0, touchdown: false, turnover: false, reason: "Incomplete pass")
            return
        }
        let wr = players[idx]
        let nearestDef = players.filter { !$0.isOffense }.map { hypot($0.x - wr.x, $0.y - wr.y) }.min() ?? 99
        let catchProb = nearestDef > 2.4 ? 0.90 : (nearestDef > 1.2 ? 0.68 : 0.42)
        let roll = Double.random(in: 0...1)

        if roll <= catchProb {
            players[idx].hasBall = true
            drillCompletions += 1
            if players[idx].y >= 100.0 {
                let gained = 100 - ballYardline
                endPlay(yardsGained: gained, touchdown: true, turnover: false, reason: "TOUCHDOWN PASS!")
            } else {
                phase = .liveRunner
            }
        } else if nearestDef < 1.4 && roll > 0.88 {
            endPlay(yardsGained: 0, touchdown: false, turnover: true, reason: "INTERCEPTED!")
        } else {
            endPlay(yardsGained: 0, touchdown: false, turnover: false, reason: "Incomplete pass")
        }
    }

    private func endPlay(yardsGained: Int, touchdown: Bool, turnover: Bool, reason: String) {
        stopLoop()
        let playName = selectedPlay?.name ?? "Play"
        if selectedPlay?.category == .run {
            drillRushingYards += max(0, yardsGained)
        } else {
            drillPassingYards += max(0, yardsGained)
        }
        drillProgressYards += max(0, yardsGained)
        recordPlay(name: playName, yards: yardsGained, countered: wasCounteredThisPlay, summary: reason)

        if touchdown {
            userScore += 7
            ballYardline = 25
            down = 1
            yardsToGo = 10
            finishDriveOrEvaluate(message: reason, scoredTD: true, turnover: false)
            return
        }

        if turnover {
            finishDriveOrEvaluate(message: reason, scoredTD: false, turnover: true)
            return
        }

        ballYardline = max(1, min(99, ballYardline + yardsGained))
        if yardsGained >= yardsToGo {
            down = 1
            yardsToGo = min(10, 100 - ballYardline)
        } else {
            down += 1
            yardsToGo = max(1, yardsToGo - yardsGained)
        }

        if down > 4 {
            finishDriveOrEvaluate(message: "Turnover on downs", scoredTD: false, turnover: true)
        } else {
            finishDriveOrEvaluate(message: reason, scoredTD: false, turnover: false)
        }
    }

    private func finishSpecialDrillOrPossession(fgGood: Bool) {
        switch mode {
        case .liveEvent(let ev) where ev.challengeType == .fgDrill:
            if fgGood {
                phase = .gameEnded(won: true)
            } else if drillAttempt >= drillMaxAttempts {
                phase = .gameEnded(won: false)
            } else {
                drillAttempt += 1
                phase = .playbook
            }
        default:
            simulateCpuPossessionOrEndDrive()
        }
    }

    private func finishDriveOrEvaluate(message: String, scoredTD: Bool, turnover: Bool) {
        switch mode {
        case .liveEvent(let ev):
            switch ev.challengeType {
            case .passingDrill:
                if drillCompletions >= 2 { phase = .gameEnded(won: true); return }
            case .rushingDrill:
                if drillRushingYards >= 30 { phase = .gameEnded(won: true); return }
            case .oklahoma, .comeback:
                if scoredTD { phase = .gameEnded(won: true); return }
            case .fgDrill:
                break
            case .fullQuarter:
                if clockSeconds == 0 { phase = .gameEnded(won: userScore >= cpuScore); return }
            }
            if turnover || drillAttempt >= drillMaxAttempts {
                phase = .gameEnded(won: false)
            } else {
                drillAttempt += 1
                phase = .playOver(message: message)
            }

        case .h2hDrive, .lvlDrive:
            if scoredTD || turnover {
                phase = .gameEnded(won: scoredTD)
            } else {
                phase = .playOver(message: message)
            }

        case .seasonGame:
            if scoredTD || turnover {
                simulateCpuPossessionOrEndDrive()
            } else if clockSeconds == 0 {
                if quarter < 4 {
                    quarter += 1
                    clockSeconds = 90
                    phase = .playOver(message: "End of Q\(quarter - 1)")
                } else {
                    phase = .gameEnded(won: userScore > cpuScore)
                }
            } else {
                phase = .playOver(message: message)
            }
        }
    }

    private func simulateCpuPossessionOrEndDrive() {
        switch mode {
        case .h2hDrive, .lvlDrive:
            phase = .gameEnded(won: userScore > 0)
        case .seasonGame:
            let cpuScored = Double.random(in: 0...1) < (Double(defenseOvr) > 85 ? 0.25 : 0.42)
            if cpuScored { cpuScore += [3, 7].randomElement() ?? 3 }
            clockSeconds = max(0, clockSeconds - 22)
            ballYardline = 25
            down = 1
            yardsToGo = 10
            if clockSeconds == 0 && quarter >= 4 {
                phase = .gameEnded(won: userScore >= cpuScore)
            } else {
                if clockSeconds == 0 { quarter += 1; clockSeconds = 90 }
                phase = .playOver(message: cpuScored ? "CPU drove and scored" : "Defense forced a stop!")
            }
        case .liveEvent:
            phase = .gameEnded(won: userScore > cpuScore)
        }
    }

    private func recordPlay(name: String, yards: Int, countered: Bool, summary: String) {
        playFilm.append(PlayLogEntry(playName: name, yards: yards, wasCountered: countered, summary: summary))
    }

    public func nextPlayFromPlayOver() {
        phase = .playbook
    }

    public var totalPassingYards: Int { drillPassingYards }
    public var totalRushingYards: Int { drillRushingYards }

    private func setupFormation(play: PlayDefinition) {
        let los = Double(ballYardline)
        let flip = isPlayFlipped ? -1.0 : 1.0
        let offSpd = Double(offenseOvr)
        let defSpd = Double(defenseOvr)

        players = [
            // Offense (11)
            SimPlayerNodeState(id: "o_qb", role: "QB", isOffense: true, x: 0, y: los - 4, speedStat: offSpd, tackleOrEluStat: offSpd, hasBall: true),
            SimPlayerNodeState(id: "o_hb", role: "HB", isOffense: true, x: -1.8 * flip, y: los - 6.5, speedStat: offSpd + 4, tackleOrEluStat: offSpd, routeWaypoints: play.routes["HB"] ?? []),
            SimPlayerNodeState(id: "o_wr1", role: "WR1", isOffense: true, x: -15 * flip, y: los - 0.5, speedStat: offSpd + 6, tackleOrEluStat: offSpd, routeWaypoints: play.routes["WR1"] ?? []),
            SimPlayerNodeState(id: "o_wr2", role: "WR2", isOffense: true, x: 15 * flip, y: los - 0.5, speedStat: offSpd + 5, tackleOrEluStat: offSpd, routeWaypoints: play.routes["WR2"] ?? []),
            SimPlayerNodeState(id: "o_te", role: "TE", isOffense: true, x: 6.5 * flip, y: los - 0.8, speedStat: offSpd, tackleOrEluStat: offSpd, routeWaypoints: play.routes["TE"] ?? []),
            SimPlayerNodeState(id: "o_ol1", role: "OL1", isOffense: true, x: -4, y: los - 0.5, speedStat: 60, tackleOrEluStat: offSpd),
            SimPlayerNodeState(id: "o_ol2", role: "OL2", isOffense: true, x: -2, y: los - 0.5, speedStat: 60, tackleOrEluStat: offSpd),
            SimPlayerNodeState(id: "o_ol3", role: "OL3", isOffense: true, x: 0, y: los - 0.3, speedStat: 60, tackleOrEluStat: offSpd),
            SimPlayerNodeState(id: "o_ol4", role: "OL4", isOffense: true, x: 2, y: los - 0.5, speedStat: 60, tackleOrEluStat: offSpd),
            SimPlayerNodeState(id: "o_ol5", role: "OL5", isOffense: true, x: 4, y: los - 0.5, speedStat: 60, tackleOrEluStat: offSpd),
            SimPlayerNodeState(id: "o_fb", role: "FB", isOffense: true, x: 1.5 * flip, y: los - 4.5, speedStat: offSpd - 4, tackleOrEluStat: offSpd),
            // Defense (11)
            SimPlayerNodeState(id: "d_dl1", role: "DL1", isOffense: false, x: -3.5, y: los + 1.0, speedStat: defSpd - 6, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_dl2", role: "DL2", isOffense: false, x: -1.0, y: los + 1.0, speedStat: defSpd - 8, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_dl3", role: "DL3", isOffense: false, x: 1.5, y: los + 1.0, speedStat: defSpd - 8, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_dl4", role: "DL4", isOffense: false, x: 4.0, y: los + 1.0, speedStat: defSpd - 6, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_lb1", role: "LB1", isOffense: false, x: -4.5, y: los + 4.5, speedStat: defSpd, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_lb2", role: "LB2", isOffense: false, x: 0.0, y: los + 4.8, speedStat: defSpd + 1, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_lb3", role: "LB3", isOffense: false, x: 4.5, y: los + 4.5, speedStat: defSpd, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_cb1", role: "CB1", isOffense: false, x: -15 * flip, y: los + 4.0, speedStat: defSpd + 4, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_cb2", role: "CB2", isOffense: false, x: 15 * flip, y: los + 4.0, speedStat: defSpd + 4, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_s1", role: "S1", isOffense: false, x: -7, y: los + 12.0, speedStat: defSpd + 3, tackleOrEluStat: defSpd),
            SimPlayerNodeState(id: "d_s2", role: "S2", isOffense: false, x: 7, y: los + 12.0, speedStat: defSpd + 3, tackleOrEluStat: defSpd)
        ]

        ball = SimBallState(x: 0, y: los - 4, z: 1.2)
    }
}
