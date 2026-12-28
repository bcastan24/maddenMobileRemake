import SwiftUI

// MARK: - S05 / S06 Live Events US Map & Elevated Card Carousel

public struct LiveEventsMapView: View {
    @EnvironmentObject private var store: GameStore
    let onLaunchEvent: (LiveEvent) -> Void

    @State private var selectedEventId: String = SeedCatalogs.liveEvents.first(where: { !$0.isTutorial })?.id ?? SeedCatalogs.liveEvents[0].id
    @State private var showCarousel: Bool = true
    @State private var showRewardsTab: Bool = false

    public init(onLaunchEvent: @escaping (LiveEvent) -> Void) {
        self.onLaunchEvent = onLaunchEvent
    }

    private var visibleEvents: [LiveEvent] {
        SeedCatalogs.liveEvents.filter { !$0.isTutorial }
    }

    private var selectedEvent: LiveEvent {
        visibleEvents.first(where: { $0.id == selectedEventId }) ?? visibleEvents[0]
    }

    public var body: some View {
        ZStack {
            // S05 Dark Stylized US Map Backdrop
            usMapBackdrop(tint: MMTheme.Colors.modeEvents)

            // Floating Map Pins
            GeometryReader { geo in
                ForEach(visibleEvents) { ev in
                    let isDone = store.completedLiveEventIds.contains(ev.id)
                    let isLocked = store.profile.level < ev.minLevel
                    let isSelected = ev.id == selectedEvent.id
                    Button {
                        selectedEventId = ev.id
                        showCarousel = true
                    } label: {
                        VStack(spacing: 2) {
                            ZStack {
                                Circle()
                                    .fill(isLocked ? MMTheme.Colors.surfaceRaised : (isDone ? MMTheme.Colors.success : MMTheme.Colors.modeEvents))
                                    .frame(width: isSelected ? 34 : 26, height: isSelected ? 34 : 26)
                                    .overlay(Circle().stroke(.white, lineWidth: isSelected ? 2 : 1))
                                Image(systemName: isLocked ? "lock.fill" : (isDone ? "checkmark" : "football.fill"))
                                    .font(.system(size: isSelected ? 13 : 10, weight: .bold))
                                    .foregroundStyle(isLocked ? MMTheme.Colors.textMuted : (isDone ? .white : MMTheme.Colors.onWarning))
                            }
                            Text(ev.programName.uppercased())
                                .font(MMTheme.Typography.condensed(8.5, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(MMTheme.Colors.bg.opacity(0.85))
                        }
                    }
                    .position(x: geo.size.width * (ev.mapX / 100.0), y: geo.size.height * (ev.mapY / 100.0) * 0.62)
                }
            }

            // Bottom Elevated Card Carousel (S06)
            VStack {
                HStack {
                    Text("\(visibleEvents.count) ACTIVE LIVE EVENTS")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.modeEvents)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(MMTheme.Colors.bg.opacity(0.85))
                        .overlay(Rectangle().stroke(MMTheme.Colors.modeEvents.opacity(0.6), lineWidth: 1))
                    Spacer()
                    MMButton(showCarousel ? "HIDE CARDS" : "SHOW CARDS", variant: .metallic(underline: MMTheme.Colors.modeEvents)) {
                        withAnimation(.easeInOut(duration: 0.2)) { showCarousel.toggle() }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)

                Spacer()

                if showCarousel {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(visibleEvents) { ev in
                                liveEventCard(ev)
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                    .padding(.bottom, 10)
                }
            }
        }
    }

    private func liveEventCard(_ ev: LiveEvent) -> some View {
        let isDone = store.completedLiveEventIds.contains(ev.id)
        let isLocked = store.profile.level < ev.minLevel
        let team = SeedTeamsAndPlayers.team(abbr: ev.cpuTeamAbbr)

        return VStack(alignment: .leading, spacing: 6) {
            // Top Stadium Banner + Team Crest + EXPIRES IN
            HStack {
                MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(ev.title.uppercased())
                        .font(MMTheme.Typography.condensed(13.5, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text(ev.programName.uppercased())
                            .font(MMTheme.Typography.mono(8.5, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.modeEvents)
                        Text("· \(ev.expiresMinutesFromNow)M LEFT")
                            .font(MMTheme.Typography.mono(8.5, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                }
                Spacer()
                if isDone {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(MMTheme.Colors.successText)
                }
            }

            // Star Difficulty + Challenge | Rewards toggle
            HStack(spacing: 6) {
                HStack(spacing: 1) {
                    ForEach(0..<4, id: \.self) { starIdx in
                        Image(systemName: Double(starIdx) + 0.5 <= ev.starRating ? "star.fill" : "star")
                            .font(.system(size: 9))
                            .foregroundStyle(MMTheme.Colors.modeEvents)
                    }
                }
                Spacer()
                Button("■ Challenge") { showRewardsTab = false }
                    .font(MMTheme.Typography.condensed(9.5, weight: .heavy))
                    .foregroundStyle(!showRewardsTab ? MMTheme.Colors.text : MMTheme.Colors.textMuted)
                Text("|").foregroundStyle(MMTheme.Colors.border)
                Button("▪ Rewards") { showRewardsTab = true }
                    .font(MMTheme.Typography.condensed(9.5, weight: .heavy))
                    .foregroundStyle(showRewardsTab ? MMTheme.Colors.text : MMTheme.Colors.textMuted)
            }

            if showRewardsTab {
                Text("1st Win: \(ev.firstWinCoins.formatted()) Coins + \(ev.xpReward) XP" + (ev.rewardCollectibleId != nil ? " + Collectible" : ""))
                    .font(MMTheme.Typography.condensed(10.5, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.successText)
                    .frame(height: 30, alignment: .topLeading)
            } else {
                Text(ev.description)
                    .font(MMTheme.Typography.condensed(10.5, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .lineLimit(2)
                    .frame(height: 30, alignment: .topLeading)
            }

            HStack {
                if isLocked {
                    Label("LOCKED LV \(ev.minLevel)", systemImage: "lock.fill")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.dangerText)
                } else {
                    Text(ev.isRepeatable ? "↻ REPEATABLE" : "1ST WIN BONUS")
                        .font(MMTheme.Typography.mono(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.accentText)
                }
                Spacer()
                MMButton("PLAY · 🔥 \(ev.staminaCost)", variant: isLocked ? .metallic(underline: MMTheme.Colors.danger) : .success, isDisabled: isLocked || store.profile.staminaCurrent < ev.staminaCost) {
                    if store.spendStamina(ev.staminaCost) {
                        onLaunchEvent(ev)
                    }
                }
            }
        }
        .padding(10)
        .frame(width: 268, height: 150)
        .background(MMTheme.Colors.surface.opacity(0.95))
        .overlay(Rectangle().stroke(selectedEvent.id == ev.id ? MMTheme.Colors.modeEvents : MMTheme.Colors.border, lineWidth: selectedEvent.id == ev.id ? 2 : 1))
    }

    private func usMapBackdrop(tint: Color) -> some View {
        ZStack {
            LinearGradient(
                colors: [MMTheme.Colors.bg, tint.opacity(0.18), MMTheme.Colors.bg],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Subtle USA grid coordinates lines
            GeometryReader { geo in
                Path { p in
                    for i in 1...8 {
                        let x = geo.size.width * CGFloat(i) / 9.0
                        p.move(to: CGPoint(x: x, y: 0))
                        p.addLine(to: CGPoint(x: x, y: geo.size.height))
                    }
                    for j in 1...5 {
                        let y = geo.size.height * CGFloat(j) / 6.0
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: geo.size.width, y: y))
                    }
                }
                .stroke(tint.opacity(0.14), lineWidth: 1)

                // Abstract US landmass contour silhouette
                RoundedRectangle(cornerRadius: 48)
                    .fill(tint.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 48).stroke(tint.opacity(0.32), lineWidth: 1.5))
                    .padding(.horizontal, 46)
                    .padding(.vertical, 28)
            }
        }
    }
}

// MARK: - S16 / S16b Head-to-Head Map, Rail & Light-Framed Matchup Popup

public struct H2HHubView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenGameplan: () -> Void
    let onLaunchDrive: (H2HMatch) -> Void

    @State private var activePopupMatch: H2HMatch?
    @State private var infoRailMessage: String?

    private let rivals: [(name: String, team: String, ovr: Int, x: Double, y: Double)] = [
        ("Patriots99", "NE", 84, 80, 28),
        ("BayAreaBoss", "SF", 81, 18, 42),
        ("LegionOfBoom12", "SEA", 86, 20, 22),
        ("KansasKingdom", "KC", 88, 52, 46),
        ("CowboyNation", "DAL", 79, 48, 66),
        ("SteelCurtain", "PIT", 83, 68, 38)
    ]

    public init(onOpenGameplan: @escaping () -> Void, onLaunchDrive: @escaping (H2HMatch) -> Void) {
        self.onOpenGameplan = onOpenGameplan
        self.onLaunchDrive = onLaunchDrive
    }

    public var body: some View {
        ZStack {
            // S16 Crimson US Map Background
            LinearGradient(
                colors: [Color(hex: 0x2A080C), MMTheme.Colors.modeH2H.opacity(0.32), MMTheme.Colors.bg],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Map Pins for Rivals
            GeometryReader { geo in
                ForEach(rivals, id: \.name) { r in
                    let team = SeedTeamsAndPlayers.team(abbr: r.team)
                    Button {
                        let match = store.startH2HMatch(opponentName: r.name, teamAbbr: r.team, ovr: r.ovr)
                        activePopupMatch = match
                    } label: {
                        VStack(spacing: 2) {
                            MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 30)
                                .shadow(color: .black, radius: 4)
                            Text("\(r.name) · \(r.ovr)")
                                .font(MMTheme.Typography.mono(8.5, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(MMTheme.Colors.bg.opacity(0.85))
                        }
                    }
                    .position(x: geo.size.width * (r.x / 100.0), y: geo.size.height * (r.y / 100.0))
                }
            }

            HStack {
                // Left Panel: Division & Active Matches
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.profile.division.rawValue.uppercased())
                            .font(MMTheme.Typography.condensed(16, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.warningText)
                        Text("\(store.profile.fansTotal.formatted()) FANS")
                            .font(MMTheme.Typography.mono(12, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                    }
                    .padding(10)
                    .frame(width: 220, alignment: .leading)
                    .background(MMTheme.Colors.surface.opacity(0.92))
                    .overlay(Rectangle().stroke(MMTheme.Colors.modeH2H, lineWidth: 1.5))

                    Text("ACTIVE MATCHES")
                        .font(MMTheme.Typography.condensed(11, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)

                    ScrollView {
                        VStack(spacing: 6) {
                            ForEach(store.h2hMatches.prefix(6)) { match in
                                let opp = SeedTeamsAndPlayers.team(abbr: match.opponentTeamAbbr)
                                Button {
                                    activePopupMatch = match
                                } label: {
                                    HStack(spacing: 8) {
                                        MMTeamCrest(abbr: opp.abbr, primaryHex: opp.primaryHex, secondaryHex: opp.secondaryHex, size: 24)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(match.opponentName.uppercased())
                                                .font(MMTheme.Typography.condensed(11, weight: .heavy))
                                                .foregroundStyle(MMTheme.Colors.text)
                                                .lineLimit(1)
                                            Text("\(match.userScore)-\(match.opponentScore) · DRIVE \(min(6, match.driveNumber))/6")
                                                .font(MMTheme.Typography.mono(9, weight: .bold))
                                                .foregroundStyle(match.status == "completed" ? MMTheme.Colors.successText : MMTheme.Colors.warningText)
                                        }
                                        Spacer()
                                    }
                                    .padding(8)
                                    .background(MMTheme.Colors.surface.opacity(0.9))
                                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                                }
                            }
                        }
                    }
                    .frame(width: 220)
                }
                .padding(12)

                Spacer()

                // S16 Right 4-Button Vertical Action Rail
                VStack(spacing: 8) {
                    railButton("STRATEGY", icon: "shield.lefthalf.filled") { onOpenGameplan() }
                    railButton("RIVALS", icon: "person.2.fill") {
                        let pick = rivals.randomElement()!
                        activePopupMatch = store.startH2HMatch(opponentName: pick.name, teamAbbr: pick.team, ovr: pick.ovr)
                    }
                    railButton("FRIENDS", icon: "star.fill") {
                        infoRailMessage = "Local Rivals & Division bots synced automatically for offline drives."
                    }
                    railButton("LEADERS", icon: "list.number") {
                        infoRailMessage = "Hall of Fame Target: 10,000,000 Fans (Currently \(store.profile.fansTotal.formatted()))."
                    }
                }
                .padding(.trailing, 12)
            }

            if let infoRailMessage {
                VStack {
                    Spacer()
                    HStack {
                        Text(infoRailMessage)
                            .font(MMTheme.Typography.condensed(12, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                        Button("OK") { self.infoRailMessage = nil }
                            .font(MMTheme.Typography.condensed(11, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.warningText)
                    }
                    .padding(10)
                    .background(MMTheme.Colors.surfaceRaised)
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                    .padding(.bottom, 12)
                }
            }

            // S16b Light-Framed H2H Matchup Popup
            if let m = activePopupMatch {
                h2hMatchupModal(m)
            }
        }
    }

    private func railButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                Text(title)
                    .font(MMTheme.Typography.condensed(9, weight: .heavy))
            }
            .foregroundStyle(MMTheme.Colors.text)
            .frame(width: 68, height: 48)
            .background(MMTheme.Colors.gunmetalGradient)
            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.2))
        }
    }

    private func h2hMatchupModal(_ match: H2HMatch) -> some View {
        let userTeam = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
        let oppTeam = SeedTeamsAndPlayers.team(abbr: match.opponentTeamAbbr)

        return ZStack {
            Color.black.opacity(0.75).ignoresSafeArea().onTapGesture { activePopupMatch = nil }
            VStack(spacing: 12) {
                HStack {
                    Text("HEAD-TO-HEAD MATCHUP")
                        .font(MMTheme.Typography.condensed(16, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.onModalChrome)
                    Spacer()
                    Text("STAKES: ±\(match.fanStakes.formatted()) FANS")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.accent)
                    Button("×") { activePopupMatch = nil }
                        .font(MMTheme.Typography.condensed(18, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.onModalChrome)
                        .padding(.leading, 8)
                }

                HStack(spacing: 20) {
                    // User side
                    HStack(spacing: 8) {
                        MMTeamHelmet(abbr: userTeam.abbr, primaryHex: userTeam.primaryHex, secondaryHex: userTeam.secondaryHex, facingRight: true, size: 64)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.profile.displayName)
                                .font(MMTheme.Typography.condensed(13, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.onModalChrome)
                            Text("OVR \(store.profile.teamOvr) · LV \(store.profile.level)")
                                .font(MMTheme.Typography.mono(10, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.borderInput)
                        }
                    }

                    Text("\(match.userScore) - \(match.opponentScore)")
                        .font(MMTheme.Typography.mono(22, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.onModalChrome)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .overlay(Rectangle().stroke(MMTheme.Colors.borderInput, lineWidth: 1))

                    // Opponent side
                    HStack(spacing: 8) {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(match.opponentName.uppercased())
                                .font(MMTheme.Typography.condensed(13, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.onModalChrome)
                            Text("OVR \(match.opponentOvr) · LV \(match.opponentLevel)")
                                .font(MMTheme.Typography.mono(10, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.borderInput)
                        }
                        MMTeamHelmet(abbr: oppTeam.abbr, primaryHex: oppTeam.primaryHex, secondaryHex: oppTeam.secondaryHex, facingRight: false, size: 64)
                    }
                }

                // Drive pips
                HStack(spacing: 6) {
                    Text("DRIVE \(min(6, match.driveNumber))/6")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.onModalChrome)
                    ForEach(1...6, id: \.self) { idx in
                        Circle()
                            .fill(idx < match.driveNumber ? MMTheme.Colors.success : MMTheme.Colors.borderInput.opacity(0.4))
                            .frame(width: 9, height: 9)
                    }
                }

                HStack(spacing: 10) {
                    MMButton("SCOUT COUNTERS (\(match.opponentGameplanPlayIds.count))", variant: .lightFramed(underline: MMTheme.Colors.accent)) {
                        store.showToast("Scouting Report", "\(match.opponentName) has \(match.opponentGameplanPlayIds.count) active Defensive Gameplan plays.")
                    }
                    Spacer()
                    if match.status == "active" {
                        MMButton("PLAY · 🔥 1", variant: .success, isDisabled: store.profile.staminaCurrent < 1) {
                            if store.spendStamina(1) {
                                activePopupMatch = nil
                                onLaunchDrive(match)
                            }
                        }
                    }
                }
            }
            .padding(18)
            .frame(width: 530)
            .background(MMTheme.Colors.modalChrome)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
    }
}

// MARK: - S17 Defensive Gameplan

public struct GameplanView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DEFENSIVE GAMEPLAN")
                        .font(MMTheme.Typography.condensed(18, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)
                    Text("Select up to 5 plays to counter in Head-to-Head & LvL drives (\(store.gameplanPlayIds.count)/5 armed).")
                        .font(MMTheme.Typography.condensed(12, weight: .medium))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 185), spacing: 10)], spacing: 10) {
                    ForEach(SeedCatalogs.plays.filter { $0.isCounterable }) { play in
                        let isArmed = store.gameplanPlayIds.contains(play.id)
                        Button {
                            store.toggleGameplanPlay(play.id)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(play.name.uppercased())
                                        .font(MMTheme.Typography.condensed(13, weight: .heavy))
                                        .foregroundStyle(MMTheme.Colors.text)
                                    Text("\(play.formation) · \(play.category.rawValue)")
                                        .font(MMTheme.Typography.condensed(10, weight: .medium))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                }
                                Spacer()
                                Image(systemName: isArmed ? "shield.fill" : "shield")
                                    .foregroundStyle(isArmed ? MMTheme.Colors.dangerText : MMTheme.Colors.textMuted)
                            }
                            .padding(10)
                            .background(isArmed ? MMTheme.Colors.danger.opacity(0.22) : MMTheme.Colors.surfaceRaised)
                            .overlay(Rectangle().stroke(isArmed ? MMTheme.Colors.dangerText : MMTheme.Colors.border, lineWidth: isArmed ? 1.8 : 1))
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(MMTheme.Colors.bg)
    }
}

// MARK: - S18 Seasons Hub (16-Game Strip + Facing Helmets)

public struct SeasonsHubView: View {
    @EnvironmentObject private var store: GameStore
    let onLaunchGame: (SeasonGame) -> Void

    public init(onLaunchGame: @escaping (SeasonGame) -> Void) {
        self.onLaunchGame = onLaunchGame
    }

    public var body: some View {
        VStack(spacing: 12) {
            if let camp = store.seasonCampaign {
                let userTeam = SeedTeamsAndPlayers.team(abbr: camp.userTeamAbbr)
                let currentGame = camp.games.first(where: { $0.weekNumber == camp.currentWeek }) ?? camp.games.last

                // 16-Game Schedule Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(camp.games) { g in
                            let opp = SeedTeamsAndPlayers.team(abbr: g.opponentTeamAbbr)
                            let isCur = g.weekNumber == camp.currentWeek
                            VStack(spacing: 2) {
                                Text("W\(g.weekNumber)")
                                    .font(MMTheme.Typography.mono(8.5, weight: .bold))
                                    .foregroundStyle(isCur ? MMTheme.Colors.modeSeason : MMTheme.Colors.textMuted)
                                MMTeamCrest(abbr: opp.abbr, primaryHex: opp.primaryHex, secondaryHex: opp.secondaryHex, size: 22)
                                Text(g.status == "final" ? (g.userScore >= g.cpuScore ? "W" : "L") : (isCur ? "TODAY" : opp.abbr))
                                    .font(MMTheme.Typography.mono(8.5, weight: .bold))
                                    .foregroundStyle(g.status == "final" ? (g.userScore >= g.cpuScore ? MMTheme.Colors.successText : MMTheme.Colors.dangerText) : MMTheme.Colors.text)
                            }
                            .frame(width: 48, height: 56)
                            .background(isCur ? MMTheme.Colors.surfaceRaised : MMTheme.Colors.surface)
                            .overlay(Rectangle().stroke(isCur ? MMTheme.Colors.modeSeason : MMTheme.Colors.border, lineWidth: isCur ? 2 : 1))
                        }
                    }
                    .padding(.horizontal, 14)
                }

                if camp.status == "eliminated" || camp.status == "completed" {
                    Spacer()
                    Text(camp.status == "completed" ? "SUPER BOWL SEASON COMPLETE!" : "MISSED PLAYOFFS (\(camp.wins)-\(camp.losses))")
                        .font(MMTheme.Typography.condensed(24, weight: .heavy))
                        .foregroundStyle(camp.status == "completed" ? MMTheme.Colors.warningText : MMTheme.Colors.dangerText)
                    MMButton("START SEASON \(camp.seasonNumber + 1)", variant: .success) {
                        store.startNewSeason()
                    }
                    Spacer()
                } else if let g = currentGame {
                    let oppTeam = SeedTeamsAndPlayers.team(abbr: g.opponentTeamAbbr)
                    HStack(spacing: 26) {
                        // Facing Team Helmets Stage
                        VStack(spacing: 6) {
                            MMTeamHelmet(abbr: userTeam.abbr, primaryHex: userTeam.primaryHex, secondaryHex: userTeam.secondaryHex, facingRight: true, size: 88)
                            Text(userTeam.fullName.uppercased())
                                .font(MMTheme.Typography.condensed(14, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("OVR \(store.profile.teamOvr) · \(camp.wins)-\(camp.losses)")
                                .font(MMTheme.Typography.mono(10.5, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.accentText)
                        }

                        VStack(spacing: 8) {
                            Text("SEASON \(camp.seasonNumber) · \(g.roundLabel.uppercased())")
                                .font(MMTheme.Typography.mono(10.5, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.modeSeason)
                            Text("TODAY'S GAME")
                                .font(MMTheme.Typography.condensed(22, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("\(oppTeam.stadiumName)")
                                .font(MMTheme.Typography.condensed(11, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                            MMButton(g.status == "in_progress" ? "RESUME (\(g.userScore)-\(g.cpuScore))" : "PLAY GAME · 🔥 1", variant: .success, isDisabled: store.profile.staminaCurrent < 1 && g.status == "pending") {
                                if g.status == "in_progress" || store.spendStamina(1) {
                                    onLaunchGame(g)
                                }
                            }
                        }

                        VStack(spacing: 6) {
                            MMTeamHelmet(abbr: oppTeam.abbr, primaryHex: oppTeam.primaryHex, secondaryHex: oppTeam.secondaryHex, facingRight: false, size: 88)
                            Text(oppTeam.fullName.uppercased())
                                .font(MMTheme.Typography.condensed(14, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("OVR \(72 + camp.seasonNumber * 2)")
                                .font(MMTheme.Typography.mono(10.5, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.warningText)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(MMTheme.Colors.surfaceRaised.opacity(0.9))
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))
                    .padding(.horizontal, 14)
                }
            } else {
                Spacer()
                Text("START A 16-GAME NFL SEASON")
                    .font(MMTheme.Typography.condensed(24, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text("Play 16 weeks, make the Playoffs, and win the Super Bowl for a 99 OBJ Season Master Collectible.")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                MMButton("KICKOFF SEASON 1", variant: .success) {
                    store.startNewSeason()
                }
                Spacer()
            }
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [MMTheme.Colors.bg, MMTheme.Colors.modeSeason.opacity(0.15), MMTheme.Colors.bg],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

// MARK: - S19 / S20 Leagues Hub & 2-Column LvL Tournament Scoreboard

public struct LeaguesHubView: View {
    @EnvironmentObject private var store: GameStore
    let onLaunchLvLDrive: (LeagueTournament) -> Void

    @State private var leagueNameDraft = "Gridiron Legends"
    @State private var chatDraft = ""
    @State private var subView: String = "Hub" // Hub | LvL | Chat | Info

    public init(onLaunchLvLDrive: @escaping (LeagueTournament) -> Void) {
        self.onLaunchLvLDrive = onLaunchLvLDrive
    }

    public var body: some View {
        if let league = store.league {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    ForEach(["Hub", "LvL", "Chat", "Info"], id: \.self) { t in
                        MMButton(t, variant: subView == t ? .primary : .metallic(underline: MMTheme.Colors.modeLeagues)) {
                            subView = t
                        }
                    }
                    Spacer()
                    Text("\(league.name.uppercased()) · \(league.members.count) MEMBERS")
                        .font(MMTheme.Typography.mono(10.5, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.modeLeagues)
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(MMTheme.Colors.surface)
                .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

                if subView == "Hub" {
                    leagueFourTileHub(league)
                } else if subView == "LvL" {
                    lvlScoreboardView(league)
                } else if subView == "Chat" {
                    leagueChatView(league)
                } else {
                    leagueRosterView(league)
                }
            }
        } else {
            VStack(spacing: 14) {
                Spacer()
                Text("JOIN OR CREATE AN NFL LEAGUE")
                    .font(MMTheme.Typography.condensed(22, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                ZStack(alignment: .leading) {
                    if leagueNameDraft.isEmpty {
                        Text("Enter League Name...")
                            .font(MMTheme.Typography.condensed(13, weight: .medium))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                            .padding(.horizontal, 10)
                    }
                    TextField("", text: $leagueNameDraft)
                        .font(MMTheme.Typography.condensed(14, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 10)
                        .frame(height: 38)
                }
                .frame(width: 280)
                .background(MMTheme.Colors.bg)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))

                MMButton("CREATE / JOIN LEAGUE", variant: .success) {
                    store.createOrJoinLeague(name: leagueNameDraft)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MMTheme.Colors.bg)
        }
    }

    // S19 4-Tile Hub + League Season Achievement Bars
    private func leagueFourTileHub(_ league: LeagueState) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                hubTile("LEAGUE INFO", subtitle: "\(league.members.count) Members · Min \(league.minOvr) OVR", icon: "shield.fill", accent: MMTheme.Colors.modeLeagues) {
                    subView = "Info"
                }
                hubTile("CHAMPIONSHIPS", subtitle: "Internal Bracket Tournament", icon: "crown.fill", accent: MMTheme.Colors.warningText) {
                    if league.activeTournament == nil { store.spinLvLTournament(type: "championship") }
                    subView = "LvL"
                }
                hubTile("LvL TOURNAMENT", subtitle: league.activeTournament != nil ? "\(league.activeTournament!.userLeagueScore) - \(league.activeTournament!.rivalLeagueScore)" : "Spin 3-Drive Matchup", icon: "flame.fill", accent: MMTheme.Colors.dangerText) {
                    subView = "LvL"
                }
                hubTile("LEAGUE CHAT", subtitle: "\(league.chat.count) Messages", icon: "bubble.left.and.bubble.right.fill", accent: MMTheme.Colors.successText) {
                    subView = "Chat"
                }
            }
            .padding(.horizontal, 14)

            // 99 OVR League Achievement Trackers
            VStack(alignment: .leading, spacing: 6) {
                Text("LEAGUE MASTER ACHIEVEMENTS (99 JERRY RICE / 99 EMMITT SMITH)")
                    .font(MMTheme.Typography.condensed(11, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.warningText)
                HStack(spacing: 12) {
                    achievementMeter("PASSING YARDS (RICE)", cur: league.passingYardsProgress, target: 25_000)
                    achievementMeter("RUSHING YARDS (EMMITT)", cur: league.rushingYardsProgress, target: 15_000)
                    achievementMeter("SEASON WINS (HESTER)", cur: league.seasonWinsProgress, target: 64)
                }
            }
            .padding(10)
            .background(MMTheme.Colors.surfaceRaised)
            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
            .padding(.horizontal, 14)
        }
        .padding(.vertical, 10)
    }

    private func hubTile(_ title: String, subtitle: String, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 26))
                    .foregroundStyle(accent)
                Text(title)
                    .font(MMTheme.Typography.condensed(14, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text(subtitle)
                    .font(MMTheme.Typography.condensed(10.5, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 146, maxHeight: 146)
            .background(MMTheme.Colors.surfaceRaised)
            .overlay(Rectangle().stroke(accent.opacity(0.6), lineWidth: 1.5))
        }
    }

    private func achievementMeter(_ title: String, cur: Int, target: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title)
                    .font(MMTheme.Typography.condensed(9.5, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                Text("\(cur)/\(target)")
                    .font(MMTheme.Typography.mono(9, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.successText)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(MMTheme.Colors.bg)
                    Rectangle()
                        .fill(MMTheme.Colors.modeLeagues)
                        .frame(width: geo.size.width * min(1, CGFloat(cur) / CGFloat(max(1, target))))
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity)
    }

    // S20 2-Column LvL Scoreboard
    private func lvlScoreboardView(_ league: LeagueState) -> some View {
        VStack(spacing: 10) {
            if let t = league.activeTournament {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(league.name.uppercased()): \(t.userLeagueScore)")
                            .font(MMTheme.Typography.condensed(18, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.successText)
                        Text("VS \(t.rivalLeagueName.uppercased()): \(t.rivalLeagueScore)")
                            .font(MMTheme.Typography.condensed(15, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.dangerText)
                    }
                    Spacer()
                    Text("DRIVES LEFT: \(t.userDrivesRemaining)/3")
                        .font(MMTheme.Typography.mono(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.warningText)
                    if t.status == "active" && t.userDrivesRemaining > 0 {
                        MMButton("PLAY LvL DRIVE", variant: .success) {
                            onLaunchLvLDrive(t)
                        }
                    } else {
                        MMButton("SPIN NEW MATCHUP", variant: .primary) {
                            store.spinLvLTournament(type: "lvl")
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            } else {
                HStack {
                    Text("No active LvL Tournament.")
                        .font(MMTheme.Typography.condensed(13, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Spacer()
                    MMButton("SPIN LvL TOURNAMENT", variant: .success) {
                        store.spinLvLTournament(type: "lvl")
                    }
                }
                .padding(14)
            }

            HStack(spacing: 12) {
                leagueRosterColumn(title: league.name, members: league.members, accent: MMTheme.Colors.modeLeagues)
                leagueRosterColumn(
                    title: league.activeTournament?.rivalLeagueName ?? "Rival League",
                    members: league.members.map { m in
                        LeagueMember(id: "r-\(m.id)", displayName: "Rival_\(m.teamAbbr)", teamAbbr: m.teamAbbr, ovr: m.ovr - 1, offOvr: m.offOvr, defOvr: m.defOvr, level: m.level, fans: m.fans, role: "rival", drivesLeft: 2, pointsAgainst: Int.random(in: 0...16))
                    },
                    accent: MMTheme.Colors.dangerText
                )
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
    }

    private func leagueRosterColumn(title: String, members: [LeagueMember], accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(MMTheme.Typography.condensed(12, weight: .heavy))
                .foregroundStyle(accent)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(members) { m in
                        let team = SeedTeamsAndPlayers.team(abbr: m.teamAbbr)
                        HStack(spacing: 8) {
                            MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 22)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(m.displayName)
                                    .font(MMTheme.Typography.condensed(11.5, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text("OVR \(m.ovr) (O:\(m.offOvr)/D:\(m.defOvr)) · LV \(m.level)")
                                    .font(MMTheme.Typography.mono(8.5, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            Spacer()
                            Text("\(m.drivesLeft) LEFT")
                                .font(MMTheme.Typography.mono(9, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.warningText)
                        }
                        .padding(6)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func leagueChatView(_ league: LeagueState) -> some View {
        VStack(spacing: 8) {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(league.chat) { msg in
                        HStack(alignment: .top, spacing: 6) {
                            Text(msg.senderName.uppercased() + ":")
                                .font(MMTheme.Typography.condensed(11, weight: .heavy))
                                .foregroundStyle(msg.isSystem ? MMTheme.Colors.warningText : MMTheme.Colors.accentText)
                            Text(msg.body)
                                .font(MMTheme.Typography.condensed(11.5, weight: .medium))
                                .foregroundStyle(MMTheme.Colors.text)
                            Spacer()
                        }
                        .padding(6)
                        .background(MMTheme.Colors.surfaceRaised)
                    }
                }
                .padding(.horizontal, 14)
            }

            HStack(spacing: 8) {
                ZStack(alignment: .leading) {
                    if chatDraft.isEmpty {
                        Text("Message league mates...")
                            .font(MMTheme.Typography.condensed(12, weight: .medium))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                            .padding(.horizontal, 10)
                    }
                    TextField("", text: $chatDraft)
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 10)
                        .frame(height: 34)
                }
                .background(MMTheme.Colors.bg)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

                MMButton("SEND", variant: .primary) {
                    store.sendLeagueChat(chatDraft)
                    chatDraft = ""
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
    }

    private func leagueRosterView(_ league: LeagueState) -> some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach(league.members) { m in
                    let team = SeedTeamsAndPlayers.team(abbr: m.teamAbbr)
                    HStack {
                        MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 26)
                        Text(m.displayName)
                            .font(MMTheme.Typography.condensed(14, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                        Spacer()
                        Text("\(m.role.uppercased()) · OVR \(m.ovr) · \(m.fans.formatted()) FANS")
                            .font(MMTheme.Typography.mono(10.5, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                    .padding(10)
                    .background(MMTheme.Colors.surfaceRaised)
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                }
            }
            .padding(14)
        }
    }
}
