import SwiftUI

public enum ActiveGameplayContext: Identifiable {
    case liveEvent(LiveEvent)
    case h2h(H2HMatch)
    case season(SeasonGame)
    case lvl(LeagueTournament)

    public var id: String {
        switch self {
        case .liveEvent(let e): return "ev-\(e.id)"
        case .h2h(let m): return "h2h-\(m.id.uuidString)"
        case .season(let g): return "sn-\(g.id.uuidString)"
        case .lvl(let t): return "lvl-\(t.id.uuidString)"
        }
    }
}

public struct GameplayContainerView: View {
    @EnvironmentObject private var store: GameStore
    let context: ActiveGameplayContext
    let onExit: () -> Void

    @StateObject private var sim: FootballSimEngine
    @State private var showPauseMenu = false
    @State private var reportedResult = false

    public init(context: ActiveGameplayContext, onExit: @escaping () -> Void) {
        self.context = context
        self.onExit = onExit

        let mode: SimMatchMode
        let oppAbbr: String
        let counters: Set<String>

        switch context {
        case .liveEvent(let e):
            mode = .liveEvent(e)
            oppAbbr = e.cpuTeamAbbr
            counters = []
        case .h2h(let m):
            mode = .h2hDrive(m)
            oppAbbr = m.opponentTeamAbbr
            counters = Set(m.opponentGameplanPlayIds)
        case .season(let g):
            mode = .seasonGame(g)
            oppAbbr = g.opponentTeamAbbr
            counters = []
        case .lvl(let t):
            mode = .lvlDrive(t)
            oppAbbr = "BAL"
            counters = Set(["run_hb_dive", "pass_four_verts"])
        }

        let userTeam = SeedTeamsAndPlayers.team(abbr: "KC")
        let cpuTeam = SeedTeamsAndPlayers.team(abbr: oppAbbr)
        _sim = StateObject(
            wrappedValue: FootballSimEngine(
                mode: mode,
                userTeam: userTeam,
                cpuTeam: cpuTeam,
                offenseOvr: 75,
                defenseOvr: 74,
                counteredPlayIds: counters
            )
        )
    }

    public var body: some View {
        GameplayActiveView(
            sim: sim,
            context: context,
            showPauseMenu: $showPauseMenu,
            reportedResult: $reportedResult,
            onExit: onExit
        )
        .environmentObject(store)
        .onAppear {
            syncSimRosterFromStore()
        }
    }

    private func syncSimRosterFromStore() {
        let userTeam = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
        sim.userTeam = userTeam
        sim.autoSprint = store.profile.controlPrefs.autoSprint

        let slotMappings: [(LineupSlotKey, String)] = [
            (.QB, "QB"), (.HB, "HB"), (.WR1, "WR1"), (.WR2, "WR2"), (.TE, "TE"), (.FB_FLEX, "FB")
        ]
        for (slotKey, role) in slotMappings {
            if let inst = store.lineupSlots[slotKey],
               let idx = sim.players.firstIndex(where: { $0.role == role }) {
                let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                let old = sim.players[idx]
                sim.players[idx] = SimPlayerNodeState(
                    id: old.id,
                    role: old.role,
                    displayName: tpl.lastName,
                    jerseyNumber: tpl.jerseyNumber,
                    isOffense: true,
                    x: old.x,
                    y: old.y,
                    vx: old.vx,
                    vy: old.vy,
                    speedStat: Double(tpl.stats[.SPD]),
                    tackleOrEluStat: Double(max(tpl.stats[.ELU], tpl.stats[.TRK])),
                    hasBall: old.hasBall,
                    isOpen: old.isOpen,
                    routeWaypoints: old.routeWaypoints,
                    waypointIndex: old.waypointIndex
                )
            }
        }
    }
}

private struct GameplayActiveView: View {
    @EnvironmentObject private var store: GameStore
    @ObservedObject var sim: FootballSimEngine
    let context: ActiveGameplayContext
    @Binding var showPauseMenu: Bool
    @Binding var reportedResult: Bool
    let onExit: () -> Void

    @State private var dragKnobOffset: CGSize = .zero
    @State private var audibleOpen = false

    private let receiverButtonDefs: [(role: String, badge: String, color: Color, fallbackX: CGFloat, fallbackY: CGFloat)] = [
        ("WR1", "Y", MMTheme.Colors.passY, 0.20, 0.42),
        ("TE", "X", MMTheme.Colors.passX, 0.62, 0.45),
        ("WR2", "B", MMTheme.Colors.passB, 0.80, 0.42),
        ("HB", "A", MMTheme.Colors.passA, 0.44, 0.56),
        ("FB", "LB", MMTheme.Colors.passLB, 0.56, 0.58)
    ]

    var body: some View {
        ZStack {
            // 60FPS 3D SceneKit Turf, Stadium & Multi-Part Players
            FootballSceneView(sim: sim, wideCamera: store.profile.controlPrefs.cameraWide)
                .ignoresSafeArea()

            // Projected 2D Passing Receiver Buttons + Nameplates
            if sim.phase == .liveQB || sim.phase == .preSnap {
                GeometryReader { geo in
                    ForEach(receiverButtonDefs, id: \.role) { def in
                        if let node = sim.players.first(where: { $0.role == def.role }) {
                            let projected = sim.projectedReceivers[def.role]
                            let px = min(geo.size.width - 44, max(44, projected?.x ?? (geo.size.width * def.fallbackX)))
                            let py = min(geo.size.height - 96, max(62, projected?.y ?? (geo.size.height * def.fallbackY)))

                            receiverIconButton(
                                role: def.role,
                                badge: def.badge,
                                color: def.color,
                                player: node
                            )
                            .position(x: px, y: py)
                        }
                    }
                }
            }

            // Center-Top Action Popup Banner (CATCH! / JUKE! / TOUCHDOWN! / COUNTERED!)
            if let banner = sim.actionPopupBanner {
                VStack {
                    Text(banner)
                        .font(MMTheme.Typography.condensed(20, weight: .heavy))
                        .foregroundStyle(banner == "COUNTERED!" ? MMTheme.Colors.onDanger : MMTheme.Colors.onWarning)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 6)
                        .background(banner == "COUNTERED!" ? MMTheme.Colors.danger : MMTheme.Colors.warning)
                        .overlay(Rectangle().stroke(.white, lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.6), radius: 6)
                        .padding(.top, 54)
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            // HUD Overlay (Top Broadcast Bar + Bottom Action Controls)
            VStack(spacing: 0) {
                broadcastScoreboardBar
                Spacer()
                bottomControlsOverlay
            }

            // S21 / S21b Silver-Framed PLAYCALL Modal
            if sim.phase == .playbook {
                PlaycallSheetModal(sim: sim)
            }

            // S22 Fan-Wedge Kicking Meter
            if sim.phase == .kickingWedge {
                kickingWedgeOverlay
            }

            // Play-Over Transition Banner
            if case let .playOver(message) = sim.phase {
                VStack(spacing: 10) {
                    Text(message.uppercased())
                        .font(MMTheme.Typography.condensed(20, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.onModalChrome)
                    Text("\(downString(sim.down)) & \(sim.yardsToGo) · BALL ON \(yardlineLabel(sim.ballYardline))")
                        .font(MMTheme.Typography.mono(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.accent)
                    MMButton("NEXT PLAY", variant: .success) {
                        sim.nextPlayFromPlayOver()
                    }
                }
                .padding(20)
                .frame(width: 390)
                .background(MMTheme.Colors.modalChrome)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
            }

            // S24 Light-Framed MY GAME REWARDS Modal
            if case let .gameEnded(won) = sim.phase {
                postgameRewardsModal(won: won)
            }

            // S23 Pause & Play-by-Play Film
            if showPauseMenu {
                pauseFilmOverlay
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Top Broadcast Scoreboard Bar

    private var broadcastScoreboardBar: some View {
        HStack(spacing: 10) {
            Button { showPauseMenu = true } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 32)
                    .background(MMTheme.Colors.gunmetalGradient)
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
            }

            // Teams & Score
            HStack(spacing: 8) {
                MMTeamCrest(abbr: sim.userTeam.abbr, primaryHex: sim.userTeam.primaryHex, secondaryHex: sim.userTeam.secondaryHex, size: 22)
                Text("\(sim.userTeam.abbr) \(sim.userScore)")
                    .font(MMTheme.Typography.mono(12, weight: .heavy))
                    .foregroundStyle(.white)
                Text("–")
                    .foregroundStyle(MMTheme.Colors.textMuted)
                Text("\(sim.cpuScore) \(sim.cpuTeam.abbr)")
                    .font(MMTheme.Typography.mono(12, weight: .heavy))
                    .foregroundStyle(.white)
                MMTeamCrest(abbr: sim.cpuTeam.abbr, primaryHex: sim.cpuTeam.primaryHex, secondaryHex: sim.cpuTeam.secondaryHex, size: 22)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(MMTheme.Colors.bg.opacity(0.88))
            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

            // Quarter, Clock & Down/Distance
            Text("Q\(sim.quarter)  \(clockFormatted(sim.clockSeconds))  ·  \(downString(sim.down)) & \(sim.yardsToGo)  ·  \(yardlineLabel(sim.ballYardline))")
                .font(MMTheme.Typography.mono(11, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MMTheme.Colors.bg.opacity(0.88))
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

            Spacer()

            if case let .liveEvent(ev) = context {
                Text("ATT \(sim.drillAttempt)/\(sim.drillMaxAttempts) · \(ev.challengeType.rawValue.uppercased())")
                    .font(MMTheme.Typography.mono(10, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.successText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(MMTheme.Colors.bg.opacity(0.88))
                    .overlay(Rectangle().stroke(MMTheme.Colors.successText, lineWidth: 1))
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: - Bottom Left Thumbstick & Bottom Right Action Buttons

    private var bottomControlsOverlay: some View {
        HStack(alignment: .bottom) {
            // Left Floating Analog Movement Stick (visible during live play)
            if sim.phase == .liveQB || sim.phase == .liveRunner {
                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.35))
                        .frame(width: 92, height: 92)
                        .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1.5))
                    Circle()
                        .fill(MMTheme.Colors.modalChrome.opacity(0.85))
                        .frame(width: 36, height: 36)
                        .offset(dragKnobOffset)
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            let maxR: CGFloat = 34
                            let mag = hypot(val.translation.width, val.translation.height)
                            let clamped = mag > maxR ? maxR / mag : 1.0
                            let nx = val.translation.width * clamped
                            let ny = val.translation.height * clamped
                            dragKnobOffset = CGSize(width: nx, height: ny)
                            sim.stickVector = CGPoint(x: nx / maxR, y: ny / maxR)
                        }
                        .onEnded { _ in
                            dragKnobOffset = .zero
                            sim.stickVector = .zero
                        }
                )
                .padding(.leading, 18)
                .padding(.bottom, 14)
            }

            Spacer()

            // Pre-Snap Controls (AUDIBLE | FLIP | SNAP BALL)
            if sim.phase == .preSnap {
                VStack(alignment: .trailing, spacing: 6) {
                    if audibleOpen {
                        HStack(spacing: 6) {
                            ForEach(SeedCatalogs.plays.filter { $0.category != .specialTeams }.prefix(4)) { p in
                                MMButton(p.name, variant: .lightFramed(underline: nil)) {
                                    sim.audibleTo(p)
                                    audibleOpen = false
                                }
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        MMButton("AUDIBLE", variant: .metallic(underline: nil)) {
                            audibleOpen.toggle()
                        }
                        MMButton(sim.isPlayFlipped ? "UNFLIP" : "FLIP", variant: .metallic(underline: MMTheme.Colors.warning)) {
                            sim.flipPlay()
                        }
                        MMButton("SNAP BALL", variant: .success) {
                            audibleOpen = false
                            sim.snapBall()
                        }
                    }
                }
                .padding(.trailing, 18)
                .padding(.bottom, 16)
            }

            // Live QB Controls
            if sim.phase == .liveQB {
                HStack(spacing: 8) {
                    Text("TAP = LOB · DRAG = LEAD BULLET")
                        .font(MMTheme.Typography.mono(9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.65))
                    MMButton("THROW AWAY", variant: .danger) {
                        sim.throwBallAway()
                    }
                }
                .padding(.trailing, 18)
                .padding(.bottom, 16)
            }

            // Live Ball Carrier Skill Moves
            if sim.phase == .liveRunner && store.profile.controlPrefs.useSkillButton {
                HStack(spacing: 8) {
                    MMButton("JUKE", variant: .primary) { sim.triggerSkillMove(.jukeLeft) }
                    MMButton("SPIN", variant: .primary) { sim.triggerSkillMove(.spin) }
                    MMButton("SKILL MOVE", variant: .warningTextButton) {
                        sim.triggerSkillMove(.truck)
                    }
                }
                .padding(.trailing, 18)
                .padding(.bottom, 16)
            }
        }
    }

    private func receiverIconButton(role: String, badge: String, color: Color, player: SimPlayerNodeState) -> some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(color.opacity(player.isOpen ? 0.96 : 0.78))
                    .frame(width: 34, height: 34)
                    .overlay(Circle().stroke(.white, lineWidth: player.isOpen ? 2.5 : 1.2))
                Text(badge)
                    .font(MMTheme.Typography.condensed(14, weight: .heavy))
                    .foregroundStyle(.black)
            }
            Text("#\(player.jerseyNumber) \(player.displayName.uppercased())")
                .font(MMTheme.Typography.condensed(8.5, weight: .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(Color.black.opacity(0.75))
        }
        .shadow(color: .black, radius: 3)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onEnded { val in
                    guard sim.phase == .liveQB else { return }
                    let dist = hypot(val.translation.width, val.translation.height)
                    sim.throwPass(
                        toRole: role,
                        isLob: dist < 18,
                        leadOffset: CGPoint(x: val.translation.width, y: val.translation.height)
                    )
                }
        )
    }

    // MARK: - S22 Fan-Wedge Kicking Overlay

    private var kickingWedgeOverlay: some View {
        VStack(spacing: 8) {
            Spacer()
            HStack(spacing: 16) {
                Button { sim.adjustKickAim(deltaDegrees: -3.5) } label: {
                    Text("<<< DRAG TO AIM")
                        .font(MMTheme.Typography.condensed(12, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(MMTheme.Colors.bg.opacity(0.8))
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                }

                MMFanKickMeter(aimAngleDegrees: sim.kickAimDegrees, powerFill: sim.kickPowerFill)
                    .gesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { val in
                                sim.adjustKickAim(deltaDegrees: Double(val.translation.width) * 0.08)
                                if val.translation.height < -10 {
                                    sim.kickPowerFill = min(1.0, Double(-val.translation.height) / 110.0)
                                }
                            }
                            .onEnded { val in
                                if val.translation.height < -32 {
                                    let pwr = min(1.0, max(0.35, Double(-val.translation.height) / 110.0))
                                    sim.performSwipeKick(swipePower: pwr)
                                }
                            }
                    )

                Button { sim.adjustKickAim(deltaDegrees: 3.5) } label: {
                    Text("AIM TO DRAG >>>")
                        .font(MMTheme.Typography.condensed(12, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(MMTheme.Colors.bg.opacity(0.8))
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                }
            }
            Text("SWIPE STRAIGHT UP THROUGH THE WEDGE TO KICK (\((100 - sim.ballYardline) + 17) YD FG)")
                .font(MMTheme.Typography.mono(10.5, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.8))
                .padding(.bottom, 16)
        }
    }

    // MARK: - S23 Pause & Save/Exit Overlay

    private var pauseFilmOverlay: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    Text("GAME PAUSED & PLAY FILM")
                        .font(MMTheme.Typography.condensed(18, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)
                    Spacer()
                    MMButton("RESUME", variant: .success) { showPauseMenu = false }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        if sim.playFilm.isEmpty {
                            Text("No plays run yet.")
                                .font(MMTheme.Typography.condensed(12, weight: .medium))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                        } else {
                            ForEach(sim.playFilm) { entry in
                                HStack {
                                    Text(entry.playName.uppercased())
                                        .font(MMTheme.Typography.condensed(11.5, weight: .heavy))
                                        .foregroundStyle(entry.wasCountered ? MMTheme.Colors.dangerText : MMTheme.Colors.text)
                                    Text("· \(entry.summary)")
                                        .font(MMTheme.Typography.condensed(11, weight: .medium))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                    Spacer()
                                    Text("\(entry.yards) YD")
                                        .font(MMTheme.Typography.mono(10, weight: .bold))
                                        .foregroundStyle(entry.yards > 0 ? MMTheme.Colors.successText : MMTheme.Colors.textMuted)
                                }
                                .padding(6)
                                .background(MMTheme.Colors.bg)
                            }
                        }
                    }
                }
                .frame(height: 150)

                HStack(spacing: 10) {
                    if case let .season(sg) = context {
                        MMButton("SAVE & EXIT SEASON GAME", variant: .primary) {
                            var updated = sg
                            updated.userScore = sim.userScore
                            updated.cpuScore = sim.cpuScore
                            updated.quarter = sim.quarter
                            updated.clockSeconds = sim.clockSeconds
                            updated.ballYardline = sim.ballYardline
                            updated.down = sim.down
                            updated.yardsToGo = sim.yardsToGo
                            updated.playFilm = sim.playFilm
                            store.saveSeasonGameProgress(updated)
                            onExit()
                        }
                    }
                    MMButton("QUIT TO HUB", variant: .danger) {
                        onExit()
                    }
                }
            }
            .padding(18)
            .frame(width: 480)
            .background(MMTheme.Colors.surface)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
        }
    }

    // MARK: - S24 Light-Framed MY GAME REWARDS Modal Over Yardage Ruler

    private func postgameRewardsModal(won: Bool) -> some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    HStack {
                        Text("MY GAME REWARDS")
                            .font(MMTheme.Typography.condensed(18, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.onModalChrome)
                        Spacer()
                        Text(won ? "WIN" : "LOSS")
                            .font(MMTheme.Typography.condensed(14, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 3)
                            .background(won ? MMTheme.Colors.success : MMTheme.Colors.danger)
                    }

                    HStack(spacing: 14) {
                        VStack(spacing: 2) {
                            Text("FINAL SCORE")
                                .font(MMTheme.Typography.condensed(10, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.borderInput)
                            Text("\(sim.userTeam.abbr) \(sim.userScore) – \(sim.cpuScore) \(sim.cpuTeam.abbr)")
                                .font(MMTheme.Typography.mono(18, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.onModalChrome)
                        }
                        Spacer()
                        rewardBadge(label: "PASS YDS", value: "\(sim.totalPassingYards)")
                        rewardBadge(label: "RUSH YDS", value: "\(sim.totalRushingYards)")
                        rewardBadge(label: "COIN BONUS", value: won ? "+1,500" : "+250")
                        rewardBadge(label: "XP", value: won ? "+120" : "+40")
                    }
                    .padding(10)
                    .background(Color.white)
                    .overlay(Rectangle().stroke(MMTheme.Colors.borderInput, lineWidth: 1))

                    MMButton("CONTINUE", variant: .success) {
                        commitPostgameRewards(won: won)
                        onExit()
                    }
                }
                .padding(18)

                // Yardage Ruler Footer Strip
                HStack {
                    ForEach([10, 20, 30, 40, 50, 40, 30, 20, 10], id: \.self) { yd in
                        Text("\(yd)")
                            .font(MMTheme.Typography.mono(9.5, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 5)
                .background(MMTheme.Colors.turf)
            }
            .frame(width: 500)
            .background(MMTheme.Colors.modalChrome)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .onAppear {
                if !reportedResult {
                    reportedResult = true
                }
            }
        }
    }

    private func rewardBadge(label: String, value: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(MMTheme.Typography.condensed(8.5, weight: .bold))
                .foregroundStyle(MMTheme.Colors.borderInput)
            Text(value)
                .font(MMTheme.Typography.mono(12, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.success)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(MMTheme.Colors.modalChrome)
    }

    private func commitPostgameRewards(won: Bool) {
        switch context {
        case .liveEvent(let ev):
            if ev.isTutorial {
                store.completeTutorialDrill()
            } else {
                store.completeLiveEvent(ev, won: won, passingYards: sim.totalPassingYards, rushingYards: sim.totalRushingYards)
            }
        case .h2h(let match):
            store.completeH2HDrive(matchId: match.id, points: sim.userScore, plays: sim.playFilm)
        case .season(let sg):
            var updated = sg
            updated.userScore = sim.userScore
            updated.cpuScore = sim.cpuScore
            updated.playFilm = sim.playFilm
            store.completeSeasonGame(updated, passingYards: sim.totalPassingYards, rushingYards: sim.totalRushingYards)
        case .lvl:
            store.completeLvLDrive(points: sim.userScore)
        }
    }

    private func clockFormatted(_ secs: Int) -> String {
        String(format: "%d:%02d", secs / 60, secs % 60)
    }

    private func downString(_ d: Int) -> String {
        switch d {
        case 1: return "1st"
        case 2: return "2nd"
        case 3: return "3rd"
        default: return "4th"
        }
    }

    private func yardlineLabel(_ yd: Int) -> String {
        if yd == 50 { return "50" }
        return yd < 50 ? "OWN \(yd)" : "OPP \(100 - yd)"
    }
}

// MARK: - S21 / S21b Silver-Framed PLAYCALL Chalkboard Modal + Yardage Ruler

private struct PlaycallSheetModal: View {
    @ObservedObject var sim: FootballSimEngine
    @State private var tab = "Suggested" // Suggested | Play Type | Formation
    @State private var selectedCategory: PlayCategory = .shortPass
    @State private var showTip = false

    private var filteredPlays: [PlayDefinition] {
        if tab == "Suggested" {
            let suggested = SeedCatalogs.plays.filter { $0.isSuggested }
            return suggested.isEmpty ? Array(SeedCatalogs.plays.prefix(6)) : suggested
        }
        return SeedCatalogs.plays.filter { $0.category == selectedCategory }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.42).ignoresSafeArea()
            VStack(spacing: 0) {
                // Top Chrome Header
                HStack(spacing: 8) {
                    Text("PLAYCALL")
                        .font(MMTheme.Typography.condensed(18, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.onModalChrome)

                    ForEach(["Suggested", "Play Type", "Formation"], id: \.self) { t in
                        Button { tab = t } label: {
                            Text(tab == t ? "■ \(t.uppercased())" : "▪ \(t.uppercased())")
                                .font(MMTheme.Typography.condensed(11, weight: .heavy))
                                .foregroundStyle(tab == t ? MMTheme.Colors.onModalChrome : MMTheme.Colors.borderInput)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(tab == t ? Color.white : Color.clear)
                                .overlay(Rectangle().stroke(MMTheme.Colors.borderInput.opacity(0.4), lineWidth: 1))
                        }
                    }

                    Spacer()

                    Button { sim.isPlayFlipped.toggle() } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("FLIP")
                        }
                        .font(MMTheme.Typography.condensed(11, weight: .heavy))
                        .foregroundStyle(sim.isPlayFlipped ? .white : MMTheme.Colors.onModalChrome)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(sim.isPlayFlipped ? MMTheme.Colors.accent : Color.white)
                        .overlay(Rectangle().stroke(MMTheme.Colors.borderInput, lineWidth: 1))
                    }

                    Button { showTip.toggle() } label: {
                        Text("?")
                            .font(MMTheme.Typography.mono(12, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.onModalChrome)
                            .frame(width: 24, height: 24)
                            .background(Color.white)
                            .overlay(Rectangle().stroke(MMTheme.Colors.borderInput, lineWidth: 1))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                if tab != "Suggested" {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach([PlayCategory.run, .shortPass, .longPass, .playAction, .specialTeams], id: \.self) { cat in
                                Button(cat.rawValue.uppercased()) { selectedCategory = cat }
                                    .font(MMTheme.Typography.condensed(10.5, weight: .heavy))
                                    .foregroundStyle(selectedCategory == cat ? .white : MMTheme.Colors.onModalChrome)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(selectedCategory == cat ? MMTheme.Colors.accent : Color.white.opacity(0.8))
                                    .overlay(Rectangle().stroke(MMTheme.Colors.borderInput, lineWidth: 1))
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                    }
                }

                if showTip {
                    Text("Coach Tip: Tap any play diagram below. Red route indicates primary read; gold indicates secondary targets.")
                        .font(MMTheme.Typography.condensed(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.accent)
                        .padding(.bottom, 4)
                }

                // 2x3 Chalkboard Play Diagram Grid (S21)
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(filteredPlays.prefix(6)) { play in
                            playDiagramTile(play)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                }
                .frame(maxHeight: 205)

                // Yardage Ruler + Personnel Footer
                VStack(spacing: 0) {
                    HStack {
                        ForEach([10, 20, 30, 40, 50, 40, 30, 20, 10], id: \.self) { yd in
                            Text("\(yd)")
                                .font(MMTheme.Typography.mono(9, weight: .heavy))
                                .foregroundStyle(.white.opacity(0.9))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 3)
                    .background(MMTheme.Colors.turf)

                    HStack {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(MMTheme.Colors.warningText)
                        Text("OFFENSE PERSONNEL:")
                            .font(MMTheme.Typography.condensed(10, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                        ForEach(["QB", "HB", "WR1", "TE"], id: \.self) { role in
                            if let p = sim.players.first(where: { $0.role == role }) {
                                Text("\(role) #\(p.jerseyNumber) \(p.displayName.uppercased())")
                                    .font(MMTheme.Typography.mono(9.5, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(MMTheme.Colors.bg)
                }
            }
            .frame(maxWidth: 660)
            .background(MMTheme.Colors.modalChrome)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .shadow(color: .black.opacity(0.75), radius: 14)
        }
    }

    private func playDiagramTile(_ play: PlayDefinition) -> some View {
        Button {
            sim.selectPlay(play)
        } label: {
            VStack(spacing: 0) {
                HStack {
                    Text(play.name.uppercased())
                        .font(MMTheme.Typography.condensed(11.5, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    Text(play.category.shortTag)
                        .font(MMTheme.Typography.mono(8.5, weight: .bold))
                        .foregroundStyle(play.category == .run ? MMTheme.Colors.onWarning : .white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(play.category == .run ? MMTheme.Colors.warning : MMTheme.Colors.accent)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(MMTheme.Colors.surface)

                // Black Chalkboard Diagram with White O-Line, Defensive T-Bars, and Vector Routes
                ZStack(alignment: .topTrailing) {
                    GeometryReader { geo in
                        let w = geo.size.width
                        let h = geo.size.height
                        let losY = h * 0.64

                        // Yard Line
                        Path { p in
                            p.move(to: CGPoint(x: 8, y: losY))
                            p.addLine(to: CGPoint(x: w - 8, y: losY))
                        }
                        .stroke(Color.white.opacity(0.22), lineWidth: 1)

                        // White O-Line dots + Center Square
                        HStack(spacing: 5) {
                            Circle().fill(.white).frame(width: 4, height: 4)
                            Circle().fill(.white).frame(width: 4, height: 4)
                            Rectangle().fill(.white).frame(width: 5, height: 5)
                            Circle().fill(.white).frame(width: 4, height: 4)
                            Circle().fill(.white).frame(width: 4, height: 4)
                        }
                        .position(x: w * 0.5, y: losY + 6)

                        // Defense T-bar markers
                        ForEach([-0.24, -0.08, 0.08, 0.24], id: \.self) { offset in
                            VStack(spacing: 0) {
                                Rectangle().fill(.white.opacity(0.7)).frame(width: 7, height: 1.5)
                                Rectangle().fill(.white.opacity(0.7)).frame(width: 1.5, height: 5)
                            }
                            .position(x: w * (0.5 + offset), y: losY - 9)
                        }

                        // Route Paths (Red Primary, Yellow Secondary)
                        ForEach(Array(play.routes.keys.sorted()), id: \.self) { role in
                            if let pts = play.routes[role], !pts.isEmpty {
                                let startX: CGFloat = role == "WR1" ? w * 0.16 : (role == "WR2" ? w * 0.84 : (role == "TE" ? w * 0.67 : w * 0.46))
                                let startY: CGFloat = role == "HB" ? losY + 14 : losY + 5
                                let isPrimary = role == play.primaryTargetLabel
                                Path { p in
                                    p.move(to: CGPoint(x: startX, y: startY))
                                    for pt in pts {
                                        let sx = min(w - 8, max(8, startX + CGFloat(pt.dx) * 3.0))
                                        let sy = min(h - 6, max(6, startY - CGFloat(pt.dy) * 2.2))
                                        p.addLine(to: CGPoint(x: sx, y: sy))
                                    }
                                }
                                .stroke(isPrimary ? MMTheme.Colors.dangerText : MMTheme.Colors.warningText, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                            }
                        }
                    }

                    if play.isSuggested && tab == "Suggested" {
                        Text("SUGGESTED")
                            .font(MMTheme.Typography.mono(7.5, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(MMTheme.Colors.warningText)
                            .padding(3)
                    }
                }
                .frame(height: 68)
                .background(MMTheme.Colors.bg)
            }
            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))
        }
    }
}

private extension MMButtonVariant {
    static var warningTextButton: MMButtonVariant {
        .metallic(underline: MMTheme.Colors.warningText)
    }
}
