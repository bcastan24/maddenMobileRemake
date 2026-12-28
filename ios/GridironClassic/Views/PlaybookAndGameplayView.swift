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
        case .season(let g): return "sg-\(g.id.uuidString)"
        case .lvl(let t): return "lvl-\(t.id.uuidString)"
        }
    }
}

public struct GameplayContainerView: View {
    @EnvironmentObject private var store: GameStore
    let context: ActiveGameplayContext
    let onFinish: () -> Void

    @StateObject private var sim: FootballSimEngine
    @State private var showPauseModal: Bool = false
    @State private var selectedPlayCategory: PlayCategory = .shortPass
    @State private var stickOffset: CGSize = .zero

    public init(context: ActiveGameplayContext, onFinish: @escaping () -> Void) {
        self.context = context
        self.onFinish = onFinish

        let userTeam = SeedTeamsAndPlayers.team(abbr: "KC")
        let cpuAbbr: String
        let simMode: SimMatchMode
        let counters: Set<String>

        switch context {
        case .liveEvent(let ev):
            cpuAbbr = ev.cpuTeamAbbr
            simMode = .liveEvent(ev)
            counters = []
        case .h2h(let m):
            cpuAbbr = m.opponentTeamAbbr
            simMode = .h2hDrive(m)
            counters = Set(m.opponentGameplanPlayIds)
        case .season(let g):
            cpuAbbr = g.opponentTeamAbbr
            simMode = .seasonGame(g)
            counters = []
        case .lvl(let t):
            cpuAbbr = "DAL"
            simMode = .lvlDrive(t)
            counters = ["play_hb_toss", "play_four_verts"]
        }

        _sim = StateObject(wrappedValue: FootballSimEngine(
            mode: simMode,
            userTeam: userTeam,
            cpuTeam: SeedTeamsAndPlayers.team(abbr: cpuAbbr),
            offenseOvr: 82,
            defenseOvr: 80,
            counteredPlayIds: counters
        ))
    }

    public var body: some View {
        ZStack {
            // 3D SceneKit Field
            FootballSceneView(sim: sim, wideCamera: store.profile.controlPrefs.cameraWide)
                .ignoresSafeArea()
                .gesture(swipeSkillGesture)

            VStack(spacing: 0) {
                scorebugBar
                Spacer()
                if sim.phase == .liveQB || sim.phase == .ballInAir {
                    receiverPassOverlay
                }
                Spacer()
                bottomHudOverlay
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)

            // S21 Playbook Overlay
            if sim.phase == .playbook {
                playbookOverlay
                    .zIndex(20)
            }

            // Play Over Banner
            if case let .playOver(message) = sim.phase {
                VStack(spacing: 10) {
                    Text(message.uppercased())
                        .font(MMTheme.Typography.condensed(22, weight: .heavy))
                        .foregroundStyle(sim.wasCounteredThisPlay ? MMTheme.Colors.dangerText : MMTheme.Colors.warningText)
                    MMButton("Pick Next Play", variant: .primary) {
                        sim.nextPlayFromPlayOver()
                    }
                }
                .padding(20)
                .background(MMTheme.Colors.surfaceRaised.opacity(0.95))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 1.5))
                .zIndex(30)
            }

            // S23 Pause, Drive Film & Save/Exit
            if showPauseModal {
                pauseFilmModal
                    .zIndex(40)
            }

            // S24 Post-Game Summary
            if case let .gameEnded(won) = sim.phase {
                postGameSummaryModal(won: won)
                    .zIndex(50)
            }
        }
        .onAppear {
            sim.userTeam = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
            sim.autoSprint = store.profile.controlPrefs.autoSprint
        }
        .onDisappear { sim.stopLoop() }
    }

    // MARK: - Top Broadcast Scorebug (S22-gameplay-reference.png)
    private var scorebugBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 14) {
                Text("GRIDIRON")
                    .font(MMTheme.Typography.condensed(12, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.dangerText)

                teamScoreBlock(sim.userTeam.abbr, score: sim.userScore)
                teamScoreBlock(sim.cpuTeam.abbr, score: sim.cpuScore)

                Spacer()

                Text("Q\(sim.quarter) · \(formatClock(sim.clockSeconds))")
                    .font(MMTheme.Typography.mono(12, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.warningText)
                Text("\(ordinalDown(sim.down)) & \(sim.yardsToGo) · BALL ON \(sim.ballYardline)")
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(MMTheme.Colors.gunmetalGradient.opacity(0.92))
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))

            Button {
                sim.stopLoop()
                showPauseModal = true
            } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.bg)
                    .frame(width: 36, height: 36)
                    .background(MMTheme.Colors.text)
                    .clipShape(RoundedRectangle(cornerRadius: 2))
            }
        }
    }

    private func teamScoreBlock(_ abbr: String, score: Int) -> some View {
        HStack(spacing: 5) {
            Text(abbr)
                .font(MMTheme.Typography.condensed(13, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text("\(score)")
                .font(MMTheme.Typography.mono(13, weight: .bold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(MMTheme.Colors.bg)
                .foregroundStyle(MMTheme.Colors.text)
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle().fill(MMTheme.Colors.warning).frame(width: 2, height: 10)
                }
            }
        }
    }

    // MARK: - Receiver Passing Badges (Tap = Lob, Hold/Drag = Lead Bullet)
    private var receiverPassOverlay: some View {
        HStack(spacing: 42) {
            ForEach(["WR1", "TE", "HB", "WR2"], id: \.self) { role in
                let isOpen = sim.players.first(where: { $0.role == role })?.isOpen ?? false
                ReceiverPassButton(role: role, isOpen: isOpen) { isLob, drag in
                    sim.throwPass(toRole: role, isLob: isLob, leadOffset: drag)
                }
            }
        }
    }

    // MARK: - Bottom Touch Controls (Thumbstick + Skill Moves + Kicking Meter)
    private var bottomHudOverlay: some View {
        HStack(alignment: .bottom) {
            if sim.phase == .liveQB || sim.phase == .liveRunner {
                virtualThumbstick
            } else {
                Spacer().frame(width: 100)
            }

            Spacer()

            if sim.phase == .preSnap {
                HStack(spacing: 10) {
                    MMButton("Flip Play", variant: .metallic(underline: nil)) { sim.flipPlay() }
                    MMButton("Audible", variant: .metallic(underline: MMTheme.Colors.accentText)) {
                        let alt = SeedCatalogs.plays.filter { $0.unit == .offense }.randomElement()!
                        sim.audibleTo(alt)
                    }
                    MMButton("SNAP BALL", variant: .success) { sim.snapBall() }
                }
            } else if sim.phase == .kickingAim || sim.phase == .kickingPower {
                kickingMeterView
            }

            Spacer()

            if sim.phase == .liveRunner || sim.phase == .liveQB {
                if store.profile.controlPrefs.useSkillButton {
                    HStack(spacing: 8) {
                        skillCircle("JUKE") { sim.triggerSkillMove(.jukeLeft) }
                        skillCircle("SPIN") { sim.triggerSkillMove(.spin) }
                        skillCircle("SKILL", large: true) { sim.triggerSkillMove(.truck) }
                    }
                } else {
                    Text("SWIPE FOR SKILL MOVE")
                        .font(MMTheme.Typography.mono(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .padding(8)
                        .background(MMTheme.Colors.bg.opacity(0.6))
                }
            } else {
                Spacer().frame(width: 100)
            }
        }
    }

    private var virtualThumbstick: some View {
        ZStack {
            Circle()
                .stroke(MMTheme.Colors.text.opacity(0.45), lineWidth: 2)
                .background(Circle().fill(MMTheme.Colors.bg.opacity(0.45)))
                .frame(width: 96, height: 96)
            Circle()
                .fill(MMTheme.Colors.text.opacity(0.85))
                .frame(width: 40, height: 40)
                .offset(stickOffset)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { val in
                    let maxR: CGFloat = 34
                    let dx = max(-maxR, min(maxR, val.translation.width))
                    let dy = max(-maxR, min(maxR, val.translation.height))
                    stickOffset = CGSize(width: dx, height: dy)
                    sim.stickVector = CGPoint(x: dx / maxR, y: dy / maxR)
                }
                .onEnded { _ in
                    stickOffset = .zero
                    sim.stickVector = .zero
                }
        )
    }

    private func skillCircle(_ label: String, large: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(MMTheme.Typography.condensed(large ? 12 : 10, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
                .frame(width: large ? 62 : 44, height: large ? 62 : 44)
                .background(Circle().fill(MMTheme.Colors.bg.opacity(0.75)))
                .overlay(Circle().stroke(large ? MMTheme.Colors.warningText : MMTheme.Colors.borderInput, lineWidth: 2))
        }
    }

    private var kickingMeterView: some View {
        VStack(spacing: 8) {
            Text(sim.phase == .kickingAim ? "TAP TO LOCK AIM" : "TAP TO LOCK POWER")
                .font(MMTheme.Typography.mono(11, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(MMTheme.Colors.bg.opacity(0.85))
                    .frame(width: 240, height: 22)
                RoundedRectangle(cornerRadius: 4)
                    .fill(MMTheme.Colors.accent)
                    .frame(width: 240 * sim.kickPower, height: 22)
                // Aim needle
                Rectangle()
                    .fill(abs(sim.kickAimOffset) < 0.32 ? MMTheme.Colors.successText : MMTheme.Colors.dangerText)
                    .frame(width: 6, height: 26)
                    .offset(x: 117 + CGFloat(sim.kickAimOffset) * 110)
            }
            MMButton(sim.phase == .kickingAim ? "LOCK AIM" : "KICK!", variant: .success) {
                sim.advanceKickPhase()
            }
        }
        .padding(12)
        .background(MMTheme.Colors.surfaceRaised.opacity(0.92))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 1))
    }

    private var swipeSkillGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { val in
                guard !store.profile.controlPrefs.useSkillButton else { return }
                if abs(val.translation.width) > abs(val.translation.height) {
                    sim.triggerSkillMove(val.translation.width < 0 ? .jukeLeft : .jukeRight)
                } else {
                    sim.triggerSkillMove(val.translation.height < 0 ? .truck : .spin)
                }
            }
    }

    // MARK: - S21 Playbook Overlay
    private var playbookOverlay: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ForEach([PlayCategory.run, .shortPass, .longPass, .playAction, .specialTeams], id: \.self) { cat in
                    Button { selectedPlayCategory = cat } label: {
                        Text(cat.rawValue.uppercased())
                            .font(MMTheme.Typography.condensed(12, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(selectedPlayCategory == cat ? MMTheme.Colors.accent : MMTheme.Colors.surface)
                            .foregroundStyle(MMTheme.Colors.text)
                    }
                }
                Spacer()
                Text("\(ordinalDown(sim.down)) & \(sim.yardsToGo)")
                    .font(MMTheme.Typography.mono(12, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.warningText)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(SeedCatalogs.plays.filter { $0.category == selectedPlayCategory }) { play in
                        Button { sim.selectPlay(play) } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(play.category.rawValue.uppercased())
                                    .font(MMTheme.Typography.mono(9, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.warningText)
                                // Route Diagram
                                Canvas { ctx, size in
                                    let cx = size.width / 2
                                    let cy = size.height - 10
                                    for (_, pts) in play.routes {
                                        var path = Path()
                                        path.move(to: CGPoint(x: cx, y: cy))
                                        for pt in pts {
                                            path.addLine(to: CGPoint(x: cx + pt.dx * 3, y: cy - pt.dy * 2.2))
                                        }
                                        ctx.stroke(path, with: .color(MMTheme.Colors.warningText), lineWidth: 2)
                                    }
                                }
                                .frame(height: 64)
                                Text(play.name.uppercased())
                                    .font(MMTheme.Typography.condensed(14, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text(play.formation)
                                    .font(MMTheme.Typography.condensed(10))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            .padding(10)
                            .frame(width: 155, height: 132)
                            .background(MMTheme.Colors.turf)
                            .overlay(RoundedRectangle(cornerRadius: 3).stroke(MMTheme.Colors.border, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(MMTheme.Colors.bg.opacity(0.92))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 1.5))
    }

    // MARK: - S23 Pause, Drive Film & Save/Exit
    private var pauseFilmModal: some View {
        VStack(spacing: 12) {
            Text("PAUSE & DRIVE FILM")
                .font(MMTheme.Typography.condensed(20, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if sim.playFilm.isEmpty {
                        Text("No plays run yet.")
                            .font(MMTheme.Typography.condensed(12))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    } else {
                        ForEach(sim.playFilm) { entry in
                            HStack {
                                Text(entry.playName.uppercased())
                                    .font(MMTheme.Typography.condensed(12, weight: .bold))
                                    .foregroundStyle(entry.wasCountered ? MMTheme.Colors.dangerText : MMTheme.Colors.text)
                                Spacer()
                                Text(entry.summary)
                                    .font(MMTheme.Typography.mono(10))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            .padding(6)
                            .background(MMTheme.Colors.surface)
                        }
                    }
                }
            }
            .frame(height: 150)

            HStack(spacing: 12) {
                MMButton("Resume", variant: .success) { showPauseModal = false }
                if case .season(var sg) = context {
                    MMButton("Save & Exit", variant: .primary) {
                        sg.userScore = sim.userScore
                        sg.cpuScore = sim.cpuScore
                        sg.quarter = sim.quarter
                        sg.clockSeconds = sim.clockSeconds
                        sg.ballYardline = sim.ballYardline
                        sg.down = sim.down
                        sg.yardsToGo = sim.yardsToGo
                        sg.playFilm = sim.playFilm
                        store.saveSeasonGameProgress(sg)
                        onFinish()
                    }
                } else {
                    MMButton("Forfeit / Exit", variant: .danger) { onFinish() }
                }
            }
        }
        .padding(20)
        .frame(width: 480)
        .background(MMTheme.Colors.surfaceRaised)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 1.5))
    }

    // MARK: - S24 Post-Game Summary
    private func postGameSummaryModal(won: Bool) -> some View {
        VStack(spacing: 12) {
            Text(won ? "VICTORY!" : "DRIVE / EVENT COMPLETE")
                .font(MMTheme.Typography.condensed(24, weight: .heavy))
                .foregroundStyle(won ? MMTheme.Colors.successText : MMTheme.Colors.warningText)
            Text("Final Score: \(sim.userTeam.abbr) \(sim.userScore) – \(sim.cpuScore) \(sim.cpuTeam.abbr)")
                .font(MMTheme.Typography.mono(13, weight: .bold))
                .foregroundStyle(MMTheme.Colors.text)
            Text("Pass: \(sim.totalPassingYards) yds · Rush: \(sim.totalRushingYards) yds")
                .font(MMTheme.Typography.mono(11))
                .foregroundStyle(MMTheme.Colors.textMuted)

            MMButton("Claim & Continue", variant: .success) {
                switch context {
                case .liveEvent(let ev):
                    store.completeLiveEvent(ev, won: won, passingYards: sim.totalPassingYards, rushingYards: sim.totalRushingYards)
                case .h2h(let m):
                    store.completeH2HDrive(matchId: m.id, points: sim.userScore, plays: sim.playFilm)
                case .season(var sg):
                    sg.userScore = sim.userScore
                    sg.cpuScore = sim.cpuScore
                    sg.playFilm = sim.playFilm
                    store.completeSeasonGame(sg, passingYards: sim.totalPassingYards, rushingYards: sim.totalRushingYards)
                case .lvl:
                    store.completeLvLDrive(points: sim.userScore)
                }
                onFinish()
            }
        }
        .padding(24)
        .frame(width: 400)
        .background(MMTheme.Colors.surfaceRaised)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.warning, lineWidth: 2))
    }

    private func formatClock(_ secs: Int) -> String {
        String(format: "%d:%02d", secs / 60, secs % 60)
    }

    private func ordinalDown(_ d: Int) -> String {
        switch d {
        case 1: return "1ST"
        case 2: return "2ND"
        case 3: return "3RD"
        default: return "4TH"
        }
    }
}

private struct ReceiverPassButton: View {
    let role: String
    let isOpen: Bool
    let onThrow: (_ isLob: Bool, _ drag: CGPoint) -> Void

    @State private var pressStart: Date?

    var body: some View {
        Text(role)
            .font(MMTheme.Typography.mono(11, weight: .bold))
            .foregroundStyle(MMTheme.Colors.text)
            .frame(width: 42, height: 42)
            .background(Circle().fill(MMTheme.Colors.bg.opacity(0.75)))
            .overlay(Circle().stroke(isOpen ? MMTheme.Colors.successText : MMTheme.Colors.warningText, lineWidth: 2.5))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if pressStart == nil { pressStart = Date() }
                    }
                    .onEnded { val in
                        let held = Date().timeIntervalSince(pressStart ?? Date())
                        pressStart = nil
                        onThrow(held < 0.18, CGPoint(x: val.translation.width, y: val.translation.height))
                    }
            )
    }
}
