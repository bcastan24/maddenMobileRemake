import SwiftUI

// MARK: - S05 Live Events Map & S06 Pre-Game Modal

public struct LiveEventsMapView: View {
    @EnvironmentObject private var store: GameStore
    let onLaunchEvent: (LiveEvent) -> Void
    @State private var selectedEvent: LiveEvent?

    public init(onLaunchEvent: @escaping (LiveEvent) -> Void) {
        self.onLaunchEvent = onLaunchEvent
    }

    public var body: some View {
        ZStack {
            // Carbon-fiber dark backdrop + US silhouette
            MMTheme.Colors.bg
            GeometryReader { geo in
                ZStack {
                    usMapShape(in: geo.size)
                        .fill(MMTheme.Colors.surface)
                        .overlay(usMapShape(in: geo.size).stroke(MMTheme.Colors.warning, lineWidth: 3))

                    ForEach(SeedCatalogs.liveEvents.filter { !$0.isTutorial }) { ev in
                        let isDone = store.completedLiveEventIds.contains(ev.id)
                        Button { selectedEvent = ev } label: {
                            HStack(spacing: 6) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(isDone ? MMTheme.Colors.surfaceRaised : MMTheme.Colors.danger)
                                        .frame(width: 42, height: 42)
                                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.text, lineWidth: 1.5))
                                    Image(systemName: isDone ? "checkmark" : "bolt.fill")
                                        .foregroundStyle(isDone ? MMTheme.Colors.successText : MMTheme.Colors.text)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(isDone ? "COMPLETE" : "NEW · \(ev.staminaCost) STAM")
                                        .font(MMTheme.Typography.mono(9, weight: .bold))
                                        .foregroundStyle(isDone ? MMTheme.Colors.successText : MMTheme.Colors.warningText)
                                    Text(ev.title)
                                        .font(MMTheme.Typography.condensed(12, weight: .heavy))
                                        .foregroundStyle(MMTheme.Colors.text)
                                    Text(ev.programName)
                                        .font(MMTheme.Typography.condensed(10))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                }
                            }
                            .padding(4)
                            .background(MMTheme.Colors.bg.opacity(0.75))
                        }
                        .position(
                            x: geo.size.width * (ev.mapX / 100.0),
                            y: geo.size.height * (ev.mapY / 100.0)
                        )
                    }
                }
            }
            .padding(16)
        }
        .sheet(item: $selectedEvent) { ev in
            VStack(spacing: 12) {
                Text(ev.title.uppercased())
                    .font(MMTheme.Typography.condensed(20, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text("\(ev.programName) · Difficulty: \(ev.difficulty) · Cost: \(ev.staminaCost) Stamina")
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.warningText)
                Text(ev.description)
                    .font(MMTheme.Typography.condensed(13))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .multilineTextAlignment(.center)

                let canAfford = store.profile.staminaCurrent >= ev.staminaCost
                HStack(spacing: 12) {
                    MMButton("Cancel", variant: .ghost) { selectedEvent = nil }
                    if canAfford {
                        MMButton("Play (\(ev.staminaCost) Stamina)", variant: .success) {
                            if store.spendStamina(ev.staminaCost) {
                                selectedEvent = nil
                                onLaunchEvent(ev)
                            }
                        }
                    } else {
                        MMButton("Refill Stamina (99 Cash)", variant: .primary) {
                            _ = store.refillStaminaWithCash()
                        }
                    }
                }
            }
            .padding(22)
            .background(MMTheme.Colors.surfaceRaised)
        }
    }

    private func usMapShape(in size: CGSize) -> Path {
        var p = Path()
        let w = size.width
        let h = size.height
        p.move(to: CGPoint(x: w * 0.08, y: h * 0.18))
        p.addLine(to: CGPoint(x: w * 0.25, y: h * 0.14))
        p.addLine(to: CGPoint(x: w * 0.45, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.15))
        p.addLine(to: CGPoint(x: w * 0.88, y: h * 0.10))
        p.addLine(to: CGPoint(x: w * 0.92, y: h * 0.26))
        p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.48))
        p.addLine(to: CGPoint(x: w * 0.84, y: h * 0.84))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.88))
        p.addLine(to: CGPoint(x: w * 0.72, y: h * 0.72))
        p.addLine(to: CGPoint(x: w * 0.54, y: h * 0.76))
        p.addLine(to: CGPoint(x: w * 0.48, y: h * 0.88))
        p.addLine(to: CGPoint(x: w * 0.36, y: h * 0.72))
        p.addLine(to: CGPoint(x: w * 0.14, y: h * 0.64))
        p.addLine(to: CGPoint(x: w * 0.06, y: h * 0.38))
        p.closeSubpath()
        return p
    }
}

// MARK: - S16 Head-to-Head Hub & Map

public struct H2HHubView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenGameplan: () -> Void
    let onPlayMatch: (H2HMatch) -> Void

    private let aiOpponents: [(name: String, team: String, ovr: Int)] = [
        ("SHADOW_BLITZ", "SEA", 84),
        ("CANTON_16", "DAL", 88),
        ("STEEL_CURTAIN", "PIT", 91),
        ("SNOW_PATROL", "NE", 79),
        ("MILE_HIGH_D", "DEN", 94)
    ]

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DIVISION: \(store.profile.division.rawValue.uppercased())")
                        .font(MMTheme.Typography.condensed(14, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.warningText)
                    Text("\(store.profile.fansTotal.formatted()) FANS (Hall of Fame @ 10,000,000)")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                }
                Spacer()
                MMButton("Gameplan Counters (\(store.gameplanPlayIds.count)/5)", variant: .metallic(underline: MMTheme.Colors.accentText), action: onOpenGameplan)
            }
            .padding(.horizontal, 16)
            .frame(height: 46)
            .background(MMTheme.Colors.surface)

            HStack(spacing: 16) {
                // Available Opponents
                VStack(alignment: .leading, spacing: 8) {
                    Text("FIND MATCHUP")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(aiOpponents, id: \.name) { opp in
                                HStack {
                                    Text(opp.team)
                                        .font(MMTheme.Typography.mono(11, weight: .bold))
                                        .frame(width: 34, height: 34)
                                        .background(MMTheme.Colors.accent)
                                    VStack(alignment: .leading) {
                                        Text(opp.name)
                                            .font(MMTheme.Typography.condensed(13, weight: .bold))
                                            .foregroundStyle(MMTheme.Colors.text)
                                        Text("\(opp.ovr) OVR")
                                            .font(MMTheme.Typography.mono(10))
                                            .foregroundStyle(MMTheme.Colors.accentText)
                                    }
                                    Spacer()
                                    MMButton("Play Drive", variant: .success) {
                                        let m = store.startH2HMatch(opponentName: opp.name, teamAbbr: opp.team, ovr: opp.ovr)
                                        onPlayMatch(m)
                                    }
                                }
                                .padding(8)
                                .background(MMTheme.Colors.surfaceRaised)
                                .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))
                            }
                        }
                    }
                }

                // Active Matches
                VStack(alignment: .leading, spacing: 8) {
                    Text("ACTIVE & RECENT MATCHES")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    if store.h2hMatches.isEmpty {
                        Text("No active H2H games. Challenge an opponent on the left.")
                            .font(MMTheme.Typography.condensed(12))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 8) {
                                ForEach(store.h2hMatches) { match in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("vs \(match.opponentName) (\(match.opponentTeamAbbr))")
                                                .font(MMTheme.Typography.condensed(13, weight: .bold))
                                                .foregroundStyle(MMTheme.Colors.text)
                                            Text("Score: \(match.userScore) - \(match.opponentScore) · Drive \(min(6, match.driveNumber))/6")
                                                .font(MMTheme.Typography.mono(10))
                                                .foregroundStyle(MMTheme.Colors.textMuted)
                                        }
                                        Spacer()
                                        if match.status == "active" {
                                            MMButton("Play Drive", variant: .primary) { onPlayMatch(match) }
                                        } else {
                                            Text(match.userScore >= match.opponentScore ? "WIN" : "LOSS")
                                                .font(MMTheme.Typography.mono(11, weight: .bold))
                                                .foregroundStyle(match.userScore >= match.opponentScore ? MMTheme.Colors.successText : MMTheme.Colors.dangerText)
                                        }
                                    }
                                    .padding(8)
                                    .background(MMTheme.Colors.surfaceRaised)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))
                                }
                            }
                        }
                    }
                }
            }
            .padding(14)
            .background(MMTheme.Colors.bg)
        }
    }
}

// MARK: - S17 Defensive Strategy / Gameplan Play Counters

public struct GameplanView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MM16 DEFENSIVE GAMEPLAN (\(store.gameplanPlayIds.count)/5 COUNTERS SLOTTED)")
                .font(MMTheme.Typography.condensed(16, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text("Slotted plays trigger instant 100% Countered blitzes & sacks when H2H/LvL opponents call them.")
                .font(MMTheme.Typography.condensed(12))
                .foregroundStyle(MMTheme.Colors.textMuted)

            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(SeedCatalogs.plays.filter { $0.isCounterable }) { play in
                        let slotted = store.gameplanPlayIds.contains(play.id)
                        Button {
                            store.toggleGameplanPlay(play.id)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(play.name.uppercased())
                                        .font(MMTheme.Typography.condensed(14, weight: .bold))
                                        .foregroundStyle(MMTheme.Colors.text)
                                    Text("\(play.formation) · \(play.category.rawValue)")
                                        .font(MMTheme.Typography.mono(9))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                }
                                Spacer()
                                Image(systemName: slotted ? "checkmark.shield.fill" : "shield")
                                    .foregroundStyle(slotted ? MMTheme.Colors.dangerText : MMTheme.Colors.textMuted)
                            }
                            .padding(10)
                            .background(slotted ? MMTheme.Colors.surfaceRaised : MMTheme.Colors.surface)
                            .overlay(RoundedRectangle(cornerRadius: 2).stroke(slotted ? MMTheme.Colors.dangerText : MMTheme.Colors.border, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .background(MMTheme.Colors.bg)
    }
}

// MARK: - S18 Seasons Mode Hub (16 Games + Playoffs + Super Bowl)

public struct SeasonsHubView: View {
    @EnvironmentObject private var store: GameStore
    let onPlayGame: (SeasonGame) -> Void

    public var body: some View {
        VStack(spacing: 0) {
            if let camp = store.seasonCampaign {
                let nextGame = camp.games.first(where: { $0.weekNumber == camp.currentWeek && $0.status != "final" })

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SEASON \(camp.seasonNumber) · \(camp.userTeamAbbr) (\(camp.wins)-\(camp.losses))")
                            .font(MMTheme.Typography.condensed(16, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                        Text("Status: \(camp.status.uppercased()) · Pass \(camp.passingYards) yds · Rush \(camp.rushingYards) yds")
                            .font(MMTheme.Typography.mono(10))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                    Spacer()
                    if let g = nextGame {
                        MMButton(g.status == "in_progress" ? "Resume \(g.roundLabel)" : "Play \(g.roundLabel) vs \(g.opponentTeamAbbr)", variant: .success) {
                            onPlayGame(g)
                        }
                    } else {
                        MMButton("Start Next Season", variant: .primary) {
                            store.startNewSeason()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(MMTheme.Colors.surface)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(camp.games) { game in
                            VStack(spacing: 6) {
                                Text(game.roundLabel.uppercased())
                                    .font(MMTheme.Typography.mono(10, weight: .bold))
                                    .foregroundStyle(game.weekNumber == camp.currentWeek ? MMTheme.Colors.warningText : MMTheme.Colors.textMuted)
                                Text("vs \(game.opponentTeamAbbr)")
                                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)
                                if game.status == "final" {
                                    Text("\(game.userScore) - \(game.cpuScore)")
                                        .font(MMTheme.Typography.mono(12, weight: .bold))
                                        .foregroundStyle(game.userScore >= game.cpuScore ? MMTheme.Colors.successText : MMTheme.Colors.dangerText)
                                } else if game.status == "in_progress" {
                                    Text("SAVED Q\(game.quarter)")
                                        .font(MMTheme.Typography.mono(10, weight: .bold))
                                        .foregroundStyle(MMTheme.Colors.accentText)
                                } else {
                                    Text("UPCOMING")
                                        .font(MMTheme.Typography.mono(9))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                }
                            }
                            .padding(12)
                            .frame(width: 120, height: 130)
                            .background(MMTheme.Colors.surfaceRaised)
                            .overlay(RoundedRectangle(cornerRadius: 3).stroke(game.weekNumber == camp.currentWeek ? MMTheme.Colors.warning : MMTheme.Colors.border, lineWidth: 1.5))
                        }
                    }
                    .padding(18)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MMTheme.Colors.bg)
            }
        }
    }
}

// MARK: - S19 Leagues Hub & S20 LvL Tournaments

public struct LeaguesHubView: View {
    @EnvironmentObject private var store: GameStore
    let onPlayLvL: (LeagueTournament) -> Void
    @State private var leagueNameInput: String = ""
    @State private var chatInput: String = ""

    public var body: some View {
        if let lg = store.league {
            HStack(spacing: 14) {
                // Left: Roster & League Masters
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(lg.name.uppercased()) · \(lg.members.count) MEMBERS")
                        .font(MMTheme.Typography.condensed(16, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("LEAGUE MASTERS (99 OVR)")
                            .font(MMTheme.Typography.mono(9, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.warningText)
                        Text("Jerry Rice Pass: \(lg.passingYardsProgress)/25,000 · Emmitt Rush: \(lg.rushingYardsProgress)/20,000 · Hester Wins: \(lg.seasonWinsProgress)/100")
                            .font(MMTheme.Typography.mono(9))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                    .padding(8)
                    .background(MMTheme.Colors.surfaceRaised)

                    if let tourney = lg.activeTournament {
                        HStack {
                            VStack(alignment: .leading) {
                                Text("LvL vs \(tourney.rivalLeagueName)")
                                    .font(MMTheme.Typography.condensed(13, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text("Score: \(tourney.userLeagueScore) - \(tourney.rivalLeagueScore) · Drives left: \(tourney.userDrivesRemaining)")
                                    .font(MMTheme.Typography.mono(10))
                                    .foregroundStyle(MMTheme.Colors.accentText)
                            }
                            Spacer()
                            if tourney.userDrivesRemaining > 0 {
                                MMButton("Play Drive", variant: .success) { onPlayLvL(tourney) }
                            }
                        }
                        .padding(8)
                        .background(MMTheme.Colors.turf.opacity(0.6))
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.successText, lineWidth: 1))
                    } else {
                        HStack(spacing: 8) {
                            MMButton("Spin LvL War", variant: .primary) { store.spinLvLTournament(type: "lvl") }
                            MMButton("Championship", variant: .metallic(underline: MMTheme.Colors.accentText)) { store.spinLvLTournament(type: "championship") }
                        }
                    }

                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(lg.members) { m in
                                HStack {
                                    Text("\(m.ovr) OVR").font(MMTheme.Typography.mono(10, weight: .bold)).foregroundStyle(MMTheme.Colors.accentText)
                                    Text(m.displayName).font(MMTheme.Typography.condensed(12, weight: .bold)).foregroundStyle(MMTheme.Colors.text)
                                    Spacer()
                                    Text(m.role.uppercased()).font(MMTheme.Typography.mono(9)).foregroundStyle(MMTheme.Colors.textMuted)
                                }
                                .padding(6)
                                .background(MMTheme.Colors.surface)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                // Right: League Chat
                VStack(alignment: .leading, spacing: 8) {
                    Text("LEAGUE CHAT")
                        .font(MMTheme.Typography.condensed(14, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(lg.chat) { msg in
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(msg.senderName)
                                        .font(MMTheme.Typography.mono(9, weight: .bold))
                                        .foregroundStyle(msg.isSystem ? MMTheme.Colors.warningText : MMTheme.Colors.accentText)
                                    Text(msg.body)
                                        .font(MMTheme.Typography.condensed(12))
                                        .foregroundStyle(MMTheme.Colors.text)
                                }
                                .padding(6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(MMTheme.Colors.surface)
                            }
                        }
                    }
                    HStack {
                        TextField("Message league...", text: $chatInput)
                            .textFieldStyle(.roundedBorder)
                        MMButton("Send", variant: .primary) {
                            store.sendLeagueChat(chatInput)
                            chatInput = ""
                        }
                    }
                }
                .frame(width: 290)
            }
            .padding(14)
            .background(MMTheme.Colors.bg)
        } else {
            VStack(spacing: 12) {
                Text("CREATE OR JOIN A LEAGUE")
                    .font(MMTheme.Typography.condensed(20, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                HStack {
                    TextField("League Name (e.g. Gridiron Legends)", text: $leagueNameInput)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 260)
                    MMButton("Create / Join", variant: .success) {
                        store.createOrJoinLeague(name: leagueNameInput)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MMTheme.Colors.bg)
        }
    }
}
