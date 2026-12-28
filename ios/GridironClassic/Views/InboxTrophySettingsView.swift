import SwiftUI

// MARK: - S04 Inbox & News

public struct InboxNewsView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("INBOX & GAME NEWS")
                    .font(MMTheme.Typography.condensed(16, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                MMButton("CLAIM ALL REWARDS", variant: .success, isDisabled: !store.inbox.contains(where: { !$0.isClaimed && !$0.isNewsOnly })) {
                    store.claimAllInbox()
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(store.inbox) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.isNewsOnly ? "newspaper.fill" : "gift.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(item.isClaimed ? MMTheme.Colors.textMuted : MMTheme.Colors.warningText)
                                .frame(width: 36)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title.uppercased())
                                    .font(MMTheme.Typography.condensed(13, weight: .heavy))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text(item.body)
                                    .font(MMTheme.Typography.condensed(11.5, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            Spacer()
                            if !item.isNewsOnly {
                                Text(item.isClaimed ? "CLAIMED" : "+\(item.coins.formatted()) COINS / +\(item.cash) CASH")
                                    .font(MMTheme.Typography.mono(10, weight: .bold))
                                    .foregroundStyle(item.isClaimed ? MMTheme.Colors.textMuted : MMTheme.Colors.successText)
                            }
                        }
                        .padding(12)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                }
                .padding(14)
            }
        }
    }
}

// MARK: - S25 Trophy Room & Achievements

public struct TrophyRoomView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TROPHY CASE & MASTER PROGRESS")
                            .font(MMTheme.Typography.condensed(18, weight: .heavy))
                            .foregroundStyle(MMTheme.Colors.text)
                        Text("Division: \(store.profile.division.rawValue) (\(store.profile.fansTotal.formatted()) Fans) · Mobile Master OBJ Progress")
                            .font(MMTheme.Typography.mono(10.5, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.warningText)
                    }
                    Spacer()
                }

                // Trophy counts
                HStack(spacing: 10) {
                    ForEach(["trophy_bronze", "trophy_silver", "trophy_gold", "trophy_elite", "col_domination", "col_h2h_master", "col_season_master"], id: \.self) { cid in
                        let col = SeedCatalogs.collectible(cid)
                        let qty = store.collectibles[cid] ?? 0
                        VStack(spacing: 4) {
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(col.tier.color)
                            Text(col.title.replacingOccurrences(of: " Collectible", with: "").uppercased())
                                .font(MMTheme.Typography.condensed(9.5, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                                .lineLimit(1)
                            Text("x\(qty)")
                                .font(MMTheme.Typography.mono(11, weight: .bold))
                                .foregroundStyle(qty > 0 ? MMTheme.Colors.successText : MMTheme.Colors.textMuted)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(Rectangle().stroke(col.tier.color.opacity(0.6), lineWidth: 1))
                    }
                }

                // Achievements List
                ForEach(store.achievements) { ach in
                    let ready = ach.currentValue >= ach.targetValue && !ach.isClaimed
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(ach.title.uppercased())
                                .font(MMTheme.Typography.condensed(13.5, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("\(ach.description) (\(min(ach.currentValue, ach.targetValue))/\(ach.targetValue))")
                                .font(MMTheme.Typography.condensed(11, weight: .medium))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                        }
                        Spacer()
                        if ach.isClaimed {
                            Text("COMPLETED")
                                .font(MMTheme.Typography.mono(10, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                        } else {
                            MMButton(ready ? "CLAIM +\(ach.rewardCoins.formatted())" : "IN PROGRESS", variant: ready ? .success : .metallic(underline: nil), isDisabled: !ready) {
                                store.claimAchievement(ach.id)
                            }
                        }
                    }
                    .padding(10)
                    .background(MMTheme.Colors.surfaceRaised)
                    .overlay(Rectangle().stroke(ready ? MMTheme.Colors.successText : MMTheme.Colors.border, lineWidth: 1))
                }
            }
            .padding(14)
        }
    }
}

// MARK: - S26 Settings & Local SQLite Profile

public struct SettingsProfileView: View {
    @EnvironmentObject private var store: GameStore
    @State private var nameEdit = ""

    public init() {}

    public var body: some View {
        let team = SeedTeamsAndPlayers.team(abbr: store.profile.favoriteTeamAbbr)
        ScrollView {
            HStack(alignment: .top, spacing: 14) {
                // Left: Coach Profile & SQLite Info
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        MMTeamCrest(abbr: team.abbr, primaryHex: team.primaryHex, secondaryHex: team.secondaryHex, size: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.profile.displayName)
                                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text("UID: \(store.profile.uidDisplay) · Provider: \(store.profile.linkedProvider)")
                                .font(MMTheme.Typography.mono(10, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.accentText)
                        }
                    }

                    Text("100% On-Device SQLite Save Active (`gridiron_classic.sqlite`). No external servers required.")
                        .font(MMTheme.Typography.condensed(11, weight: .medium))
                        .foregroundStyle(MMTheme.Colors.successText)

                    HStack(spacing: 8) {
                        ZStack(alignment: .leading) {
                            if nameEdit.isEmpty {
                                Text("Rename Coach (Max 14)...")
                                    .font(MMTheme.Typography.condensed(12, weight: .medium))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                                    .padding(.horizontal, 8)
                            }
                            TextField("", text: $nameEdit)
                                .font(MMTheme.Typography.condensed(12, weight: .bold))
                                .foregroundStyle(MMTheme.Colors.text)
                                .padding(.horizontal, 8)
                                .frame(height: 32)
                        }
                        .background(MMTheme.Colors.bg)
                        .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

                        MMButton("SAVE NAME", variant: .primary) {
                            if !nameEdit.isEmpty {
                                store.setDisplayName(nameEdit)
                                store.profile.onboardingStep = .complete
                                store.saveToDatabase()
                                nameEdit = ""
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        MMButton("LINK LOCAL PROFILE", variant: .metallic(underline: MMTheme.Colors.accent)) {
                            store.linkAccount(provider: "Local UID Linked")
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MMTheme.Colors.surfaceRaised)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

                // Right: Gameplay & Audio Preferences
                VStack(alignment: .leading, spacing: 10) {
                    Text("CONTROLS & AUDIO PREFERENCES")
                        .font(MMTheme.Typography.condensed(15, weight: .heavy))
                        .foregroundStyle(MMTheme.Colors.text)

                    Toggle("Auto-Sprint Ball Carrier", isOn: Binding(
                        get: { store.profile.controlPrefs.autoSprint },
                        set: { store.profile.controlPrefs.autoSprint = $0; store.saveToDatabase() }
                    ))
                    .font(MMTheme.Typography.condensed(12.5, weight: .bold))
                    .tint(MMTheme.Colors.success)

                    Toggle("Wide Broadcast Camera", isOn: Binding(
                        get: { store.profile.controlPrefs.cameraWide },
                        set: { store.profile.controlPrefs.cameraWide = $0; store.saveToDatabase() }
                    ))
                    .font(MMTheme.Typography.condensed(12.5, weight: .bold))
                    .tint(MMTheme.Colors.success)

                    Toggle("On-Screen Skill Move Button", isOn: Binding(
                        get: { store.profile.controlPrefs.useSkillButton },
                        set: { store.profile.controlPrefs.useSkillButton = $0; store.saveToDatabase() }
                    ))
                    .font(MMTheme.Typography.condensed(12.5, weight: .bold))
                    .tint(MMTheme.Colors.success)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("SFX VOLUME: \(Int(store.profile.controlPrefs.sfxVolume * 100))%")
                            .font(MMTheme.Typography.mono(10, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                        Slider(value: Binding(
                            get: { store.profile.controlPrefs.sfxVolume },
                            set: { store.profile.controlPrefs.sfxVolume = $0; store.saveToDatabase() }
                        ), in: 0...1)
                        .tint(MMTheme.Colors.accentText)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MMTheme.Colors.surfaceRaised)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
            }
            .padding(14)
        }
    }
}
