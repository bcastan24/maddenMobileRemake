import SwiftUI

// MARK: - Shared Card Helper Extension

extension MMPlayerCard {
    init(template: PlayerTemplate, showHighUpgrade: Bool = false) {
        let team = SeedTeamsAndPlayers.team(abbr: template.teamAbbr)
        self.init(
            firstName: template.firstName,
            lastName: template.lastName,
            position: template.position.rawValue,
            ovr: template.baseOvr,
            tier: template.tier,
            teamAbbr: template.teamAbbr,
            jerseyNumber: template.jerseyNumber,
            programName: template.programName,
            primaryHex: team.primaryHex,
            secondaryHex: team.secondaryHex,
            headshotUrl: template.headshotUrl,
            showHighUpgrade: showHighUpgrade
        )
    }
}

public enum AppScreenRoute: String, CaseIterable, Identifiable {
    case liveEvents = "LIVE EVENTS"
    case headToHead = "HEAD TO HEAD"
    case season = "SEASON"
    case leagues = "LEAGUES"
    case myTeam = "MY TEAM"
    case binder = "MY ITEMS"
    case sets = "SETS"
    case store = "STORE"
    case auctions = "AUCTIONS"
    case gameplan = "GAMEPLAN"
    case inbox = "INBOX & NEWS"
    case trophyRoom = "TROPHY ROOM"
    case settings = "SETTINGS"

    public var id: String { rawValue }

    public var stripeColor: Color {
        switch self {
        case .liveEvents: return MMTheme.Colors.modeEvents
        case .headToHead: return MMTheme.Colors.modeH2H
        case .season: return MMTheme.Colors.modeSeason
        case .leagues: return MMTheme.Colors.modeLeagues
        default: return .clear
        }
    }

    public var iconName: String {
        switch self {
        case .liveEvents: return "mappin.and.ellipse"
        case .headToHead: return "shield.lefthalf.filled"
        case .season: return "calendar"
        case .leagues: return "person.3.fill"
        case .myTeam: return "person.crop.rectangle.stack.fill"
        case .binder: return "tray.full.fill"
        case .sets: return "square.grid.2x2.fill"
        case .store: return "bag.fill"
        case .auctions: return "hammer.fill"
        case .gameplan: return "checklist"
        case .inbox: return "envelope.fill"
        case .trophyRoom: return "trophy.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

public struct AppRootView: View {
    @EnvironmentObject private var store: GameStore
    @State private var activeRoute: AppScreenRoute = .liveEvents
    @State private var drawerOpen: Bool = false
    @State private var activeGameplayContext: ActiveGameplayContext?
    @State private var showStaminaRefillModal: Bool = false

    public init() {}

    public var body: some View {
        ZStack {
            MMTheme.Colors.bg.ignoresSafeArea()

            if !store.isAuthenticated {
                SplashAuthView()
            } else if store.profile.onboardingStep != .complete {
                OnboardingFlowView {
                    let tutorial = SeedCatalogs.liveEvents.first(where: { $0.isTutorial }) ?? SeedCatalogs.liveEvents[0]
                    activeGameplayContext = .liveEvent(tutorial)
                }
            } else {
                mainShell
            }

            // Pack Opening Overlay (S12)
            if let packReveal = store.pendingPackReveal {
                PackOpeningOverlayView(
                    packTitle: packReveal.title,
                    items: packReveal.items,
                    onUpdateTeam: {
                        store.updateBestLineup()
                        store.pendingPackReveal = nil
                        activeRoute = .myTeam
                    },
                    onGoToSets: {
                        store.pendingPackReveal = nil
                        activeRoute = .sets
                    },
                    onContinue: {
                        store.pendingPackReveal = nil
                    }
                )
                .zIndex(50)
            }

            // Level-Up Celebration Modal (S24)
            if let newLevel = store.levelUpBanner {
                levelUpModal(level: newLevel)
                    .zIndex(60)
            }

            // Toast Notification
            if let toast = store.toastMessage {
                VStack {
                    HStack {
                        Spacer()
                        HStack(spacing: 10) {
                            Rectangle()
                                .fill(toast.isWarning ? MMTheme.Colors.warningText : MMTheme.Colors.successText)
                                .frame(width: 4)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(toast.title.uppercased())
                                    .font(MMTheme.Typography.condensed(12, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text(toast.body)
                                    .font(MMTheme.Typography.condensed(11, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            Spacer(minLength: 8)
                            Button("×") { store.toastMessage = nil }
                                .font(MMTheme.Typography.condensed(16, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                        }
                        .padding(10)
                        .frame(maxWidth: 320)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                    .padding(.top, 52)
                    .padding(.trailing, 16)
                    Spacer()
                }
                .zIndex(70)
            }
        }
        .fullScreenCover(item: $activeGameplayContext) { context in
            GameplayContainerView(context: context) {
                activeGameplayContext = nil
            }
            .environmentObject(store)
        }
        .sheet(isPresented: $showStaminaRefillModal) {
            staminaRefillSheet
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Main Shell & Top Gunmetal HUD

    private var mainShell: some View {
        ZStack(alignment: .leading) {
            VStack(spacing: 0) {
                topHeaderBar
                activeScreenBody
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if drawerOpen {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.16)) { drawerOpen = false }
                    }
                    .zIndex(19)
                sidebarDrawer
                    .transition(.move(edge: .leading))
                    .zIndex(20)
            }
        }
    }

    private var topHeaderBar: some View {
        HStack(spacing: 0) {
            MMTopResourceHUD(
                title: activeRoute.rawValue,
                showBack: drawerOpen,
                modeColor: activeRoute.stripeColor == .clear ? MMTheme.Colors.border : activeRoute.stripeColor,
                staminaCur: store.profile.staminaCurrent,
                staminaMax: store.profile.staminaMax,
                staminaTimer: store.staminaCountdownText,
                coins: store.profile.coins,
                cash: store.profile.maddenCash,
                onNavTap: {
                    withAnimation(.easeOut(duration: 0.16)) { drawerOpen.toggle() }
                }
            )
            .overlay(alignment: .trailing) {
                // OVR badge & quick shortcuts pinned cleanly on far right
                EmptyView()
            }

            // Right utility strip inside same chrome bar
            HStack(spacing: 8) {
                Button { activeRoute = .myTeam } label: {
                    HStack(spacing: 5) {
                        let team = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
                        MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 22)
                        VStack(alignment: .leading, spacing: -1) {
                            Text("\(store.profile.teamOvr) OVR")
                                .font(MMTheme.Typography.mono(10, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("LV \(store.profile.level)")
                                .font(MMTheme.Typography.mono(8, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.successText)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(MMTheme.Colors.surface)
                    .overlay(Rectangle().stroke(MMTheme.Colors.accentText.opacity(0.6), lineWidth: 1))
                }

                Button { showStaminaRefillModal = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(MMTheme.Colors.warningText)
                }
                .accessibilityLabel("Refill Stamina")

                Button { activeRoute = .inbox } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "envelope.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(store.inbox.contains(where: { !$0.isClaimed && !$0.isNewsOnly }) ? MMTheme.Colors.warningText : MMTheme.Colors.textMuted)
                        if store.inbox.contains(where: { !$0.isClaimed && !$0.isNewsOnly }) {
                            Circle().fill(MMTheme.Colors.danger).frame(width: 6, height: 6)
                        }
                    }
                    .frame(width: 26, height: 30)
                }

                Button { activeRoute = .trophyRoom } label: {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .frame(width: 26, height: 30)
                }

                Button { activeRoute = .settings } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .frame(width: 26, height: 30)
                }
            }
            .padding(.trailing, 10)
            .frame(height: MMTheme.Layout.hudHeight)
            .background(MMTheme.Colors.gunmetalGradient)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(activeRoute.stripeColor == .clear ? MMTheme.Colors.border : activeRoute.stripeColor)
                    .frame(height: 2)
            }
        }
    }

    // MARK: - S03 Sidebar Drawer with Trapezoidal Handle & Active White Gradient

    private var sidebarDrawer: some View {
        let team = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
        return ZStack(alignment: .trailing) {
            VStack(alignment: .leading, spacing: 0) {
                // Header Crest + User Stats
                HStack(spacing: 8) {
                    MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 32)
                    Text("\(store.profile.teamOvr)")
                        .font(MMTheme.Typography.mono(14, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.onAccent)
                        .frame(width: 30, height: 30)
                        .background(MMTheme.Colors.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 2))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.profile.displayName)
                            .font(MMTheme.Typography.condensed(13, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                            .lineLimit(1)
                        Text("LV \(store.profile.level) · \(store.profile.xp)/\(store.profile.xpToNextLevel) XP")
                            .font(MMTheme.Typography.mono(9, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.successText)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MMTheme.Colors.surfaceRaised)
                .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(AppScreenRoute.allCases) { route in
                            let isActive = activeRoute == route
                            Button {
                                activeRoute = route
                                withAnimation(.easeOut(duration: 0.15)) { drawerOpen = false }
                            } label: {
                                HStack(spacing: 8) {
                                    Rectangle()
                                        .fill(route.stripeColor)
                                        .frame(width: 4)
                                    Image(systemName: route.iconName)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(isActive ? MMTheme.Colors.onModalChrome : MMTheme.Colors.textMuted)
                                        .frame(width: 16)
                                    Text(route.rawValue)
                                        .font(MMTheme.Typography.condensed(12.5, weight: .heavy))
                                        .foregroundStyle(isActive ? MMTheme.Colors.onModalChrome : MMTheme.Colors.text)
                                    Spacer()
                                }
                                .frame(height: 31)
                                .background {
                                    if isActive {
                                        LinearGradient(
                                            colors: [MMTheme.Colors.modalChrome, MMTheme.Colors.modalChrome.opacity(0.65)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    } else {
                                        Color.clear
                                    }
                                }
                            }
                            Divider().background(MMTheme.Colors.border.opacity(0.35))
                        }
                    }
                }
            }
            .frame(width: MMTheme.Layout.sidebarWidth)
            .frame(maxHeight: .infinity)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .trailing) { Rectangle().fill(MMTheme.Colors.border).frame(width: 1.5) }

            // S03 Signature Trapezoidal Grab Handle
            Button {
                withAnimation(.easeOut(duration: 0.15)) { drawerOpen = false }
            } label: {
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle().fill(MMTheme.Colors.textMuted).frame(width: 3, height: 3)
                    }
                }
                .frame(width: 16, height: 54)
                .background(MMTheme.Colors.surfaceRaised)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 2))
            }
            .offset(x: 16)
            .accessibilityLabel("Close navigation drawer")
        }
    }

    @ViewBuilder
    private var activeScreenBody: some View {
        switch activeRoute {
        case .liveEvents:
            LiveEventsMapView { event in
                activeGameplayContext = .liveEvent(event)
            }
        case .myTeam:
            LineupView(onOpenBinder: { activeRoute = .binder }, onOpenAuctions: { activeRoute = .auctions })
        case .binder:
            BinderView(onOpenSets: { activeRoute = .sets }, onOpenAuctions: { activeRoute = .auctions })
        case .store:
            StoreView()
        case .sets:
            SetsHubView()
        case .auctions:
            AuctionHouseView()
        case .headToHead:
            H2HHubView(onOpenGameplan: { activeRoute = .gameplan }) { match in
                activeGameplayContext = .h2h(match)
            }
        case .gameplan:
            GameplanView()
        case .season:
            SeasonsHubView { game in
                activeGameplayContext = .season(game)
            }
        case .leagues:
            LeaguesHubView { tournament in
                activeGameplayContext = .lvl(tournament)
            }
        case .inbox:
            InboxNewsView()
        case .trophyRoom:
            TrophyRoomView()
        case .settings:
            SettingsProfileView()
        }
    }

    private func levelUpModal(level: Int) -> some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(MMTheme.Colors.warningText)
                Text("LEVEL UP! LEVEL \(level)")
                    .font(MMTheme.Typography.condensed(24, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.onModalChrome)
                Text("Stamina refilled to \(store.profile.staminaMax)/\(store.profile.staminaMax) (+1 Max Capacity) & +1,000 Bonus Coins!")
                    .font(MMTheme.Typography.condensed(13, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.borderInput)
                    .multilineTextAlignment(.center)
                MMButton("Continue Playing", variant: .success) {
                    store.levelUpBanner = nil
                }
            }
            .padding(24)
            .frame(width: 410)
            .background(MMTheme.Colors.modalChrome)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
    }

    private var staminaRefillSheet: some View {
        VStack(spacing: 14) {
            Text("STAMINA REFILL")
                .font(MMTheme.Typography.condensed(20, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text("Current Stamina: \(store.profile.staminaCurrent) / \(store.profile.staminaMax)")
                .font(MMTheme.Typography.mono(14, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)
            Text("Regenerates 1 Stamina every 10 minutes while you play or offline.")
                .font(MMTheme.Typography.condensed(12, weight: .medium))
                .foregroundStyle(MMTheme.Colors.textMuted)
            HStack(spacing: 12) {
                MMButton("Refill Full (100 Cash)", variant: .success) {
                    _ = store.refillStaminaWithCash()
                    showStaminaRefillModal = false
                }
                MMButton("Close", variant: .metallic(underline: nil)) {
                    showStaminaRefillModal = false
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MMTheme.Colors.surface)
    }
}

// MARK: - S01 / S01b Outdoor Stadium Splash & Light-Framed Account Modal

private struct SplashAuthView: View {
    @EnvironmentObject private var store: GameStore
    @State private var showAccountModal = false
    @State private var linkUidDraft = ""
    @State private var pulseTap = false

    private var coverObj: PlayerTemplate {
        SeedTeamsAndPlayers.template("mm_obj_99")
    }

    var body: some View {
        ZStack {
            // S01 Bright Outdoor Sky + Stadium Stands + Green Turf Horizon
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [MMTheme.Colors.accent, MMTheme.Colors.accentText.opacity(0.65), MMTheme.Colors.modalChrome.opacity(0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(maxHeight: .infinity)

                LinearGradient(
                    colors: [MMTheme.Colors.turf, MMTheme.Colors.bg],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 115)
                .overlay(alignment: .top) {
                    Rectangle().fill(Color.white.opacity(0.45)).frame(height: 2)
                }
            }
            .ignoresSafeArea()

            // Stadium floodlight flare
            Circle()
                .fill(Color.white.opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 40)
                .offset(x: -180, y: -90)

            HStack(spacing: 28) {
                // Left: Hero OBJ 99 Cover Card + Team Crests
                VStack(spacing: 10) {
                    MMPlayerCard(template: coverObj)
                        .scaleEffect(1.42)
                        .rotationEffect(.degrees(-4))
                        .shadow(color: .black.opacity(0.75), radius: 14, y: 6)
                        .padding(.vertical, 20)

                    HStack(spacing: 6) {
                        ForEach(["KC", "NYG", "NE", "SF", "DAL"], id: \.self) { abbr in
                            let t = SeedTeamsAndPlayers.team(abbr: abbr)
                            MMTeamCrest(abbr: t.abbr, primaryHex: t.primaryHex, secondaryHex: t.secondaryHex, size: 22)
                        }
                    }
                }
                .padding(.leading, 24)

                // Right: Classic 2015-16 Era Branding + TAP TO PLAY
                VStack(alignment: .leading, spacing: 10) {
                    Text("2015–16 CLASSIC SEASON ENGINE")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.warningText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(MMTheme.Colors.bg.opacity(0.8))
                        .overlay(Rectangle().stroke(MMTheme.Colors.warningText, lineWidth: 1))

                    VStack(alignment: .leading, spacing: -4) {
                        Text("GRIDIRON")
                            .font(MMTheme.Typography.condensed(36, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                            .shadow(color: .black.opacity(0.8), radius: 3, y: 2)
                        Text("MOBILE CLASSIC")
                            .font(MMTheme.Typography.condensed(26, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.warningText)
                            .shadow(color: .black.opacity(0.8), radius: 3, y: 2)
                    }

                    Text("32 NFL Franchises · Multi-Era Rosters · 100% On-Device SQLite Save")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(MMTheme.Colors.bg.opacity(0.55))

                    HStack(spacing: 10) {
                        MMButton("TAP TO PLAY", variant: .success) {
                            store.signIn(provider: "Guest")
                        }
                        .scaleEffect(pulseTap ? 1.03 : 1.0)
                        .onAppear {
                            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                                pulseTap = true
                            }
                        }

                        MMButton("SELECT AN ACCOUNT", variant: .lightFramed(underline: MMTheme.Colors.accent)) {
                            showAccountModal = true
                        }
                    }

                    // Bottom right "USE MULTIPLE DEVICES" badge from S01
                    Button { showAccountModal = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "iphone.and.ipad")
                                .font(.system(size: 12))
                            Text("USE MULTIPLE DEVICES / LOCAL UID")
                                .font(MMTheme.Typography.condensed(11, weight: .heavy))
                        }
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(MMTheme.Colors.bg.opacity(0.75))
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                }
            }
            .padding(20)

            // S01b Light-Framed SELECT AN ACCOUNT Modal
            if showAccountModal {
                Color.black.opacity(0.68).ignoresSafeArea()
                VStack(spacing: 12) {
                    HStack {
                        Text("SELECT AN ACCOUNT")
                            .font(MMTheme.Typography.condensed(18, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.onModalChrome)
                        Spacer()
                        Button { showAccountModal = false } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.onModalChrome)
                                .frame(width: 28, height: 28)
                                .background(MMTheme.Colors.borderInput.opacity(0.3))
                        }
                    }

                    Text("Choose a local profile or restore an existing UID:")
                        .font(MMTheme.Typography.condensed(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.borderInput)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // Styled dark UID input (zero white .roundedBorder box)
                    ZStack(alignment: .leading) {
                        if linkUidDraft.isEmpty {
                            Text("Optional: Enter UID or Nickname...")
                                .font(MMTheme.Typography.mono(12, weight: .medium))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                                .padding(.horizontal, 10)
                        }
                        TextField("", text: $linkUidDraft)
                            .font(MMTheme.Typography.mono(12, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                            .padding(.horizontal, 10)
                            .frame(height: 36)
                    }
                    .background(MMTheme.Colors.bg)
                    .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))

                    HStack(spacing: 10) {
                        MMButton("CREATE GUEST ACCOUNT", variant: .primary) {
                            store.signIn(provider: "Guest")
                            showAccountModal = false
                        }
                        MMButton("LINK LOCAL PROFILE", variant: .success) {
                            if !linkUidDraft.trimmingCharacters(in: .whitespaces).isEmpty {
                                store.setDisplayName(linkUidDraft)
                            }
                            store.signIn(provider: "Linked")
                            showAccountModal = false
                        }
                    }
                }
                .padding(18)
                .frame(width: 440)
                .background(MMTheme.Colors.modalChrome)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .shadow(color: .black.opacity(0.75), radius: 14)
            }
        }
    }
}

// MARK: - S02b Enter Name + S02 4-Column Horizontal Team Pick + S12b Welcome Pack

private struct OnboardingFlowView: View {
    @EnvironmentObject private var store: GameStore
    let onLaunchIntroDrill: () -> Void
    @State private var nameDraft: String = ""
    @State private var selectedAbbr: String = "KC"
    @State private var welcomePackOpened = false

    var body: some View {
        ZStack {
            // Subtle stadium gradient backdrop
            LinearGradient(
                colors: [MMTheme.Colors.surfaceRaised, MMTheme.Colors.bg, MMTheme.Colors.turf.opacity(0.45)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if store.profile.onboardingStep == .enterName {
                enterNameStep
            } else if store.profile.onboardingStep == .pickTeam {
                pickTeamStep
            } else if store.profile.onboardingStep == .starterPack {
                welcomePackStep
            } else {
                introDrillStep
            }
        }
    }

    // S02b ENTER A NAME
    private var enterNameStep: some View {
        VStack(spacing: 12) {
            Text("ENTER A NAME")
                .font(MMTheme.Typography.condensed(20, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.onModalChrome)

            Text("This name is displayed on Head-to-Head drives, Leagues, and Leaderboards.")
                .font(MMTheme.Typography.condensed(12, weight: .bold))
                .foregroundStyle(MMTheme.Colors.borderInput)
                .multilineTextAlignment(.center)

            ZStack(alignment: .leading) {
                if nameDraft.isEmpty {
                    Text("TYPE COACH NAME (MAX 14)")
                        .font(MMTheme.Typography.condensed(13, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .padding(.horizontal, 12)
                }
                TextField("", text: $nameDraft)
                    .font(MMTheme.Typography.condensed(14, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .onChange(of: nameDraft) { _, newValue in
                        if newValue.count > 14 {
                            nameDraft = String(newValue.prefix(14))
                        }
                    }
            }
            .background(MMTheme.Colors.bg)
            .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))

            HStack {
                Text("\(nameDraft.count)/14 CHARACTERS")
                    .font(MMTheme.Typography.mono(10, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.borderInput)
                Spacer()
                MMButton("CONTINUE", variant: .success) {
                    store.setDisplayName(nameDraft.isEmpty ? "GRIDIRON_16" : nameDraft)
                }
            }
        }
        .padding(20)
        .frame(width: 430)
        .background(MMTheme.Colors.modalChrome)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.border, lineWidth: 2))
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    // S02 SELECT YOUR TEAM (Horizontal 4-Row/Column Team Tiles with Team Crests)
    private var pickTeamStep: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SELECT YOUR TEAM")
                        .font(MMTheme.Typography.condensed(22, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)
                    Text("All 32 NFL franchises ready · Swipe left/right to browse")
                        .font(MMTheme.Typography.condensed(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                }
                Spacer()
                let chosen = SeedTeamsAndPlayers.team(abbr: selectedAbbr)
                HStack(spacing: 8) {
                    MMTeamCrest(abbr: chosen.abbr, primaryHex: chosen.primaryHex, secondaryHex: chosen.secondaryHex, size: 30)
                    Text(chosen.fullName.uppercased())
                        .font(MMTheme.Typography.condensed(13, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.warningText)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MMTheme.Colors.surfaceRaised)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
            }
            .padding(.horizontal, 18)

            // 2-row horizontal scrollable 32-team card strip matching S02 team tiles
            let rows = [GridItem(.fixed(110), spacing: 10), GridItem(.fixed(110), spacing: 10)]
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHGrid(rows: rows, spacing: 10) {
                    ForEach(SeedTeamsAndPlayers.teams) { team in
                        let isSelected = selectedAbbr == team.abbr
                        Button {
                            selectedAbbr = team.abbr
                        } label: {
                            VStack(spacing: 6) {
                                HStack {
                                    Text(team.conference.rawValue)
                                        .font(MMTheme.Typography.mono(8, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.85))
                                    Spacer()
                                    Text(team.division.rawValue.uppercased())
                                        .font(MMTheme.Typography.mono(8, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.85))
                                }
                                MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 42)
                                Text(team.name.uppercased())
                                    .font(MMTheme.Typography.condensed(12, weight: .heavy))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }
                            .padding(8)
                            .frame(width: 118, height: 110)
                            .background(
                                LinearGradient(
                                    colors: [Color(hex: team.primaryHex), MMTheme.Colors.surface],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(isSelected ? MMTheme.Colors.warningText : MMTheme.Colors.border, lineWidth: isSelected ? 2.5 : 1)
                            )
                        }
                    }
                }
                .padding(.horizontal, 18)
            }

            HStack {
                Text("Includes Bronze starters for all 30 offense/defense/ST slots + 25,000 Coins")
                    .font(MMTheme.Typography.condensed(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                Spacer()
                MMButton("CLAIM \(selectedAbbr) FRANCHISE", variant: .success) {
                    store.selectFavoriteTeam(selectedAbbr)
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.vertical, 12)
    }

    // S12b WELCOME PACK
    private var welcomePackStep: some View {
        let team = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
        return HStack(spacing: 26) {
            // Unrevealed Pack Wrapper
            Button {
                welcomePackOpened = true
                store.completeStarterPackOnboarding()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: team.primaryHex), MMTheme.Colors.surfaceRaised, Color(hex: team.secondaryHex).opacity(0.65)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 150, height: 210)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(MMTheme.Colors.warningText, lineWidth: 2)
                        )

                    VStack(spacing: 10) {
                        MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 54)
                        Text("WELCOME\nPACK")
                            .font(MMTheme.Typography.condensed(20, weight: .heavy))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Text("! TAP TO REVEAL")
                            .font(MMTheme.Typography.condensed(11, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.onWarning)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(MMTheme.Colors.warning)
                    }
                }
                .shadow(color: .black.opacity(0.75), radius: 12)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 10) {
                Text("YOUR WELCOME PACK IS READY")
                    .font(MMTheme.Typography.condensed(22, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text("30-man starter lineup seeded for \(team.fullName). Tap the Welcome Pack foil on the left to rip open 2 Gold + 3 Silver multi-era players!")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .frame(maxWidth: 340, alignment: .leading)
                MMButton("OPEN WELCOME PACK", variant: .success) {
                    store.completeStarterPackOnboarding()
                }
            }
        }
        .padding(20)
    }

    private var introDrillStep: some View {
        VStack(spacing: 14) {
            Image(systemName: "football.fill")
                .font(.system(size: 32))
                .foregroundStyle(MMTheme.Colors.warningText)
            Text("TRAINING CAMP INTRO DRILL")
                .font(MMTheme.Typography.condensed(24, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text("Tap a receiver icon (Y/X/B/A) to throw a lob pass, or hold & drag to throw a lead bullet. Trigger Skill Moves once the receiver catches it!")
                .font(MMTheme.Typography.condensed(13, weight: .medium))
                .foregroundStyle(MMTheme.Colors.textMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 460)
            HStack(spacing: 12) {
                MMButton("START DRILL", variant: .success) {
                    onLaunchIntroDrill()
                }
                MMButton("SKIP TUTORIAL", variant: .metallic(underline: nil)) {
                    store.completeTutorialDrill()
                }
            }
        }
        .padding(24)
        .background(MMTheme.Colors.surface)
        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1.5))
    }
}
