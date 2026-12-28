import SwiftUI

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
        case .liveEvents: return MMTheme.Colors.warningText
        case .headToHead: return MMTheme.Colors.accentText
        case .season: return MMTheme.Colors.successText
        case .leagues: return MMTheme.Colors.tierMaster
        default: return .clear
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
                                Text(toast.title)
                                    .font(MMTheme.Typography.condensed(13, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text(toast.body)
                                    .font(MMTheme.Typography.condensed(11, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            Button("OK") { store.toastMessage = nil }
                                .font(MMTheme.Typography.condensed(11, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.accentText)
                        }
                        .padding(10)
                        .frame(maxHeight: 56)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                    .padding(.top, 52)
                    .padding(.trailing, 16)
                    Spacer()
                }
                .zIndex(70)
            }
        }
        .fullScreenCover(item: $activeGameplayContext) { ctx in
            GameplayContainerView(context: ctx) {
                activeGameplayContext = nil
                if store.profile.onboardingStep == .introDrill {
                    store.completeTutorialDrill()
                }
            }
            .environmentObject(store)
        }
        .alert("Refill Stamina", isPresented: $showStaminaRefillModal) {
            Button("Refill (99 Cash)") { _ = store.refillStaminaWithCash() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Restore stamina to \(store.profile.staminaMax)/\(store.profile.staminaMax) for 99 Madden Cash?")
        }
    }

    // MARK: - Main Shell (Top Chrome + Slide-out Sidebar)
    private var mainShell: some View {
        ZStack(alignment: .leading) {
            VStack(spacing: 0) {
                topBar
                activeScreenBody
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if drawerOpen {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation(.easeOut(duration: 0.18)) { drawerOpen = false } }

                sidebarDrawer
                    .transition(.move(edge: .leading))
                    .zIndex(40)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.easeOut(duration: 0.18)) { drawerOpen.toggle() }
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
                    .frame(width: 40, height: 38)
            }

            Text(activeRoute.rawValue)
                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)

            // Team OVR & Level Pill
            Button { activeRoute = .myTeam } label: {
                HStack(spacing: 6) {
                    Text("\(store.profile.teamOvr)")
                        .font(MMTheme.Typography.mono(12, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(MMTheme.Colors.surface)
                        .overlay(Rectangle().stroke(MMTheme.Colors.accentText, lineWidth: 1))
                    Text("LV \(store.profile.level)")
                        .font(MMTheme.Typography.mono(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.successText)
                }
            }

            Spacer()

            // Stamina Bar
            Button { showStaminaRefillModal = true } label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(MMTheme.Colors.warningText)
                        Text("STAMINA")
                            .font(MMTheme.Typography.condensed(9, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                        Spacer()
                        Text("\(store.profile.staminaCurrent)/\(store.profile.staminaMax)")
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(MMTheme.Colors.bg)
                            Rectangle()
                                .fill(MMTheme.Colors.warning)
                                .frame(width: geo.size.width * min(1, CGFloat(store.profile.staminaCurrent) / CGFloat(max(1, store.profile.staminaMax))))
                        }
                    }
                    .frame(height: 4)
                }
                .frame(width: 112)
            }

            // Coins
            HStack(spacing: 4) {
                Circle()
                    .fill(MMTheme.Colors.warning)
                    .frame(width: 16, height: 16)
                    .overlay(Text("C").font(MMTheme.Typography.mono(9)).foregroundStyle(MMTheme.Colors.onWarning))
                Text(store.profile.coins.formatted())
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
            }

            // Cash
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(MMTheme.Colors.success)
                    .frame(width: 18, height: 12)
                    .overlay(Text("$").font(MMTheme.Typography.mono(9)).foregroundStyle(MMTheme.Colors.onSuccess))
                Text(store.profile.maddenCash.formatted())
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.successText)
            }

            // Quick Utility Icons (Mail, Trophy, Settings)
            HStack(spacing: 6) {
                Button { activeRoute = .inbox } label: {
                    Image(systemName: "envelope.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(store.inbox.contains(where: { !$0.isClaimed && !$0.isNewsOnly }) ? MMTheme.Colors.warningText : MMTheme.Colors.textMuted)
                        .frame(width: 32, height: 34)
                }
                Button { activeRoute = .trophyRoom } label: {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .frame(width: 32, height: 34)
                }
                Button { activeRoute = .settings } label: {
                    Image(systemName: "ellipsis.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                        .frame(width: 32, height: 34)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: MMTheme.Layout.hudHeight)
        .background(MMTheme.Colors.gunmetalGradient)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MMTheme.Colors.border).frame(height: 1)
        }
    }

    private var sidebarDrawer: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Player Crest Strip
            HStack(spacing: 8) {
                Text("\(store.profile.teamOvr)")
                    .font(MMTheme.Typography.mono(14, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.onAccent)
                    .frame(width: 34, height: 34)
                    .background(MMTheme.Colors.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.profile.displayName)
                        .font(MMTheme.Typography.condensed(13, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                    Text("LV \(store.profile.level) · \(store.profile.favoriteTeamAbbr) · \(store.profile.xp)/\(store.profile.xpToNextLevel) XP")
                        .font(MMTheme.Typography.mono(9, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.successText)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MMTheme.Colors.surfaceRaised)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(AppScreenRoute.allCases) { route in
                        Button {
                            activeRoute = route
                            withAnimation(.easeOut(duration: 0.15)) { drawerOpen = false }
                        } label: {
                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(route.stripeColor)
                                    .frame(width: 4)
                                Text(route.rawValue)
                                    .font(MMTheme.Typography.condensed(13, weight: .bold))
                                    .foregroundStyle(activeRoute == route ? MMTheme.Colors.text : MMTheme.Colors.textMuted)
                                    .padding(.leading, 10)
                                Spacer()
                            }
                            .frame(height: 34)
                            .background(activeRoute == route ? MMTheme.Colors.surfaceRaised : Color.clear)
                        }
                        Divider().background(MMTheme.Colors.border.opacity(0.4))
                    }
                }
            }
        }
        .frame(width: MMTheme.Layout.sidebarWidth)
        .frame(maxHeight: .infinity)
        .background(MMTheme.Colors.surface)
        .overlay(alignment: .trailing) { Rectangle().fill(MMTheme.Colors.border).frame(width: 1) }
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
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(MMTheme.Colors.warningText)
                Text("LEVEL UP! LEVEL \(level)")
                    .font(MMTheme.Typography.condensed(24, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text("Stamina refilled to \(store.profile.staminaMax)/\(store.profile.staminaMax) (+1 Max Capacity) & +1,000 Bonus Coins!")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                    .multilineTextAlignment(.center)
                MMButton("Continue Playing", variant: .success) {
                    store.levelUpBanner = nil
                }
            }
            .padding(24)
            .frame(width: 400)
            .background(MMTheme.Colors.surfaceRaised)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(MMTheme.Colors.warning, lineWidth: 2))
        }
    }
}

// MARK: - S01 Splash & Account Link

private struct SplashAuthView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        VStack(spacing: 18) {
            Text("GRIDIRON CLASSIC 16")
                .font(MMTheme.Typography.condensed(36, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text("2015–2016 ERA ULTIMATE TEAM · ALL-ERA NFL ROSTERS")
                .font(MMTheme.Typography.mono(11, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)

            HStack(spacing: 12) {
                MMButton("Play as Guest", variant: .primary) {
                    store.signIn(provider: "Guest")
                }
                MMButton("Link Apple ID", variant: .metallic(underline: MMTheme.Colors.accentText)) {
                    store.signIn(provider: "Apple ID")
                }
                MMButton("Game Center", variant: .metallic(underline: MMTheme.Colors.successText)) {
                    store.signIn(provider: "Game Center")
                }
            }
            Text("UID: \(store.profile.uidDisplay)")
                .font(MMTheme.Typography.mono(10, weight: .medium))
                .foregroundStyle(MMTheme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(colors: [MMTheme.Colors.bg, MMTheme.Colors.turf.opacity(0.45), MMTheme.Colors.bg], startPoint: .top, endPoint: .bottom)
        )
    }
}

// MARK: - S02 Onboarding Team Pick & Tutorial

private struct OnboardingFlowView: View {
    @EnvironmentObject private var store: GameStore
    let onLaunchIntroDrill: () -> Void
    @State private var selectedAbbr: String = "KC"

    var body: some View {
        VStack(spacing: 12) {
            if store.profile.onboardingStep == .pickTeam {
                Text("PICK YOUR FAVORITE NFL TEAM")
                    .font(MMTheme.Typography.condensed(22, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)

                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                        ForEach(SeedTeamsAndPlayers.teams) { team in
                            Button {
                                selectedAbbr = team.abbr
                            } label: {
                                VStack(spacing: 2) {
                                    Text(team.abbr)
                                        .font(MMTheme.Typography.condensed(14, weight: .heavy))
                                        .foregroundStyle(MMTheme.Colors.text)
                                    Text(team.name)
                                        .font(MMTheme.Typography.condensed(9, weight: .medium))
                                        .foregroundStyle(MMTheme.Colors.textMuted)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(selectedAbbr == team.abbr ? MMTheme.Colors.accent : MMTheme.Colors.surfaceRaised)
                                .overlay(RoundedRectangle(cornerRadius: 3).stroke(selectedAbbr == team.abbr ? MMTheme.Colors.warningText : MMTheme.Colors.border, lineWidth: 1.5))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }

                MMButton("Claim Starter Squad (\(selectedAbbr))", variant: .success) {
                    store.selectFavoriteTeam(selectedAbbr)
                }
            } else if store.profile.onboardingStep == .starterPack {
                Text("STARTER SQUAD READY")
                    .font(MMTheme.Typography.condensed(24, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text("30-slot roster seeded for \(store.profile.favoriteTeamAbbr). Next up: Training Camp passing drill.")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                MMButton("Proceed to Training Camp", variant: .primary) {
                    store.completeStarterPackOnboarding()
                }
            } else {
                Text("TRAINING CAMP INTRO DRILL")
                    .font(MMTheme.Typography.condensed(24, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Text("Complete 2 passes downfield using tap/drag passing icons and ball-carrier skill moves.")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                HStack(spacing: 12) {
                    MMButton("Start Drill", variant: .success) {
                        onLaunchIntroDrill()
                    }
                    MMButton("Skip Tutorial", variant: .ghost) {
                        store.completeTutorialDrill()
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MMTheme.Colors.bg)
    }
}
