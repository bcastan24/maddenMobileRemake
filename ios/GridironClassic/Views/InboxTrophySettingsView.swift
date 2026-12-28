import SwiftUI
import UIKit

// MARK: - S04 News & Inbox

public struct InboxNewsView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("NEWS & INBOX")
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                MMButton("Claim All", variant: .success) {
                    store.claimAllInbox()
                }
            }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(store.inbox) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title.uppercased())
                                    .font(MMTheme.Typography.condensed(14, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.text)
                                Text(item.body)
                                    .font(MMTheme.Typography.condensed(12))
                                    .foregroundStyle(MMTheme.Colors.textMuted)
                            }
                            Spacer()
                            if item.isNewsOnly {
                                Text("NEWS").font(MMTheme.Typography.mono(10)).foregroundStyle(MMTheme.Colors.accentText)
                            } else if item.isClaimed {
                                Text("CLAIMED").font(MMTheme.Typography.mono(10)).foregroundStyle(MMTheme.Colors.successText)
                            } else {
                                Text("+\(item.coins) C / +\(item.cash) $")
                                    .font(MMTheme.Typography.mono(10, weight: .bold))
                                    .foregroundStyle(MMTheme.Colors.warningText)
                            }
                        }
                        .padding(10)
                        .background(MMTheme.Colors.surfaceRaised)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))
                    }
                }
            }
        }
        .padding(16)
        .background(MMTheme.Colors.bg)
    }
}

// MARK: - S25 Trophy Room & Achievements

public struct TrophyRoomView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(store.achievements) { goal in
                    let done = goal.currentValue >= goal.targetValue
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("[\(goal.category.uppercased())] \(goal.title.uppercased())")
                                .font(MMTheme.Typography.condensed(14, weight: .heavy))
                                .foregroundStyle(MMTheme.Colors.text)
                            Text(goal.description)
                                .font(MMTheme.Typography.condensed(12))
                                .foregroundStyle(MMTheme.Colors.textMuted)
                            ProgressView(value: min(1.0, Double(goal.currentValue) / Double(goal.targetValue)))
                                .tint(done ? MMTheme.Colors.successText : MMTheme.Colors.accentText)
                        }
                        Spacer()
                        Text("\(min(goal.currentValue, goal.targetValue))/\(goal.targetValue)")
                            .font(MMTheme.Typography.mono(11, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.text)
                        if goal.isClaimed {
                            Text("CLAIMED").font(MMTheme.Typography.mono(10, weight: .bold)).foregroundStyle(MMTheme.Colors.successText)
                        } else if done {
                            MMButton("Claim", variant: .success) {
                                store.claimAchievement(goal.id)
                            }
                        }
                    }
                    .padding(12)
                    .background(MMTheme.Colors.surfaceRaised)
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))
                }
            }
            .padding(16)
        }
        .background(MMTheme.Colors.bg)
    }
}

// MARK: - S26 Settings & Profile

public struct SettingsProfileView: View {
    @EnvironmentObject private var store: GameStore

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("UID: \(store.profile.uidDisplay) · Provider: \(store.profile.linkedProvider)")
                            .font(MMTheme.Typography.mono(12, weight: .bold))
                            .foregroundStyle(MMTheme.Colors.accentText)
                        Text("Personal non-distributed build · All-Era NFL Rosters Active")
                            .font(MMTheme.Typography.condensed(12))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                    }
                    Spacer()
                    MMButton("Copy UID", variant: .primary) {
                        UIPasteboard.general.string = store.profile.uidDisplay
                        store.showToast("UID Copied", store.profile.uidDisplay)
                    }
                    MMButton("Link Apple ID", variant: .metallic(underline: MMTheme.Colors.accentText)) {
                        store.linkAccount(provider: "Apple ID")
                    }
                }
                .padding(12)
                .background(MMTheme.Colors.surfaceRaised)

                Toggle("Skill Move Button Mode (Off = Field Swipes)", isOn: $store.profile.controlPrefs.useSkillButton)
                    .onChange(of: store.profile.controlPrefs.useSkillButton) { _, _ in store.saveToDisk() }
                Toggle("Auto-Sprint Ball Carrier", isOn: $store.profile.controlPrefs.autoSprint)
                    .onChange(of: store.profile.controlPrefs.autoSprint) { _, _ in store.saveToDisk() }
                Toggle("Wide Broadcast Camera", isOn: $store.profile.controlPrefs.cameraWide)
                    .onChange(of: store.profile.controlPrefs.cameraWide) { _, _ in store.saveToDisk() }

                HStack {
                    Text("SFX Volume").font(MMTheme.Typography.condensed(13, weight: .bold))
                    Slider(value: $store.profile.controlPrefs.sfxVolume, in: 0...1)
                    Text("Crowd Volume").font(MMTheme.Typography.condensed(13, weight: .bold))
                    Slider(value: $store.profile.controlPrefs.crowdVolume, in: 0...1)
                }
            }
            .padding(16)
        }
        .background(MMTheme.Colors.bg)
    }
}
