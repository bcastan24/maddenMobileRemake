# Build Log — Gridiron Classic Mobile (iOS SwiftUI + SceneKit)

Date: 2026-12-28
Target: Native iOS 17+ Landscape (`ios/GridironClassic/`) compiled via GitHub Actions `macos-latest` (`XcodeGen` + `xcodebuild` -> `GridironClassic-unsigned.ipa` for Sideloadly).
Data layer: Local JSON-persisted `GameStore` conforming to `GameDataRepository` (`Supabase` live backend swap happens in `/replica-backend`).

> **Windows Host Compilation Note:** Because Xcode and the iOS Simulator are macOS-only, Swift compilation of `ios/GridironClassic/` is verified by pushing to the private GitHub repo and running `.github/workflows/ios-ipa.yml` on `macos-latest`.

## Screen Status (`S01`–`S26`)

| ID | Screen | Status | File(s) | Notes |
| --- | --- | --- | --- | --- |
| S01 | Splash & Account Link | done (uncompiled on Windows) | `Views/AppRootView.swift` | Guest / Apple ID / Game Center sign-in & UID display; OAuth wiring in `/replica-backend`. |
| S02 | Onboarding Team Pick & Tutorial | done (uncompiled on Windows) | `Views/AppRootView.swift` | All 32 NFL teams grid, 30-slot starter squad, Starter Pack, Training Camp drill. |
| S03 | Home Hub & Persistent Shell | done (uncompiled on Windows) | `Views/AppRootView.swift` | MM16 gunmetal top HUD + 220pt left sidebar drawer with colored mode stripes. |
| S04 | News & Inbox Modal | done (uncompiled on Windows) | `Views/InboxTrophySettingsView.swift` | Feed & `Claim All` reward collection. |
| S05 | Live Events Map | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | US silhouette map with timed/themed pins (`Domination`, `Freeze`, `Daily Warm-Up`). |
| S06 | Live Event Pre-Game Modal | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | Difficulty, stamina check, and 99-Cash stamina refill prompt. |
| S07 | My Team — Lineup | done (uncompiled on Windows) | `Views/LineupAndBinderView.swift` | 30-slot Offense/Defense/Special formation grid + `Best Lineup` + Boost readout. |
| S08 | Player Inspector & Swap | done (uncompiled on Windows) | `Views/LineupAndBinderView.swift` | Flippable stats card, side-by-side stat compare, and bench swap. |
| S09 | Item Binder (My Items) | done (uncompiled on Windows) | `Views/LineupAndBinderView.swift` | Tier/name filtering, collectibles/trophies, bulk quicksell, Sell AH shortcut. |
| S10 | Sets Hub & Set Detail | done (uncompiled on Windows) | `Views/StoreAndSetsView.swift` | Categories, `Auto Add`, unslot, `Claim`, non-repeatable lock. |
| S11 | Store & Packs | done (uncompiled on Windows) | `Views/StoreAndSetsView.swift` | Featured/Packs/Bundles/Refills with multi-era pack odds. |
| S12 | Pack Opening Sequence | done (uncompiled on Windows) | `Views/StoreAndSetsView.swift` | Tap-to-rip pack, Reveal All, `HIGH` upgrade badges, `Update Team`, `Go To Sets`. |
| S13 | Auction House — Browse & Search | done (uncompiled on Windows) | `Views/AuctionHouseView.swift` | Horizontal card strip, LED green countdowns, `Search` filter modal, Refresh. |
| S14 | Auction House — Bid, BIN & My Auctions | done (uncompiled on Windows) | `Views/AuctionHouseView.swift` | Atomic local bid/outbid refund, BIN, claim coins net of 10% tax. |
| S15 | Auction House — Post Auction | done (uncompiled on Windows) | `Views/AuctionHouseView.swift` | Start/BIN validation, duration selector, 10% tax net payout preview. |
| S16 | Head-to-Head Hub & Map | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | 13-tier Division ladder (up to 10M Fans), active matches, AI opponents. |
| S17 | Defensive Strategy / Gameplan | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | 5-slot MM16 play counter builder. |
| S18 | Seasons Mode Hub | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | 16-game NFL schedule + Playoffs + Super Bowl + Save & Exit badge. |
| S19 | Leagues Hub | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | Create/Join, League Chat, Roster, 99 OVR League Master trackers. |
| S20 | League vs. League & Championships | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | Spin LvL/Championship & play 3 drives. |
| S21 | On-Field Playbook Overlay | done (uncompiled on Windows) | `Views/PlaybookAndGameplayView.swift` | Category tabs & `Canvas` route art cards. |
| S22 | On-Field 3D Football Gameplay | done (uncompiled on Windows) | `Engine/FootballSceneView.swift`, `Views/PlaybookAndGameplayView.swift` | SceneKit 3D stadium + 22 players + 60Hz physics + virtual stick + skill moves + lead pass + kick meter. |
| S23 | In-Game Pause & Play Film | done (uncompiled on Windows) | `Views/PlaybookAndGameplayView.swift` | Play-by-play film log + Season `Save & Exit` / Forfeit. |
| S24 | Post-Game / Drive Summary | done (uncompiled on Windows) | `Views/PlaybookAndGameplayView.swift` | Final score, passing/rushing yards, reward grants, Level-Up modal. |
| S25 | Trophy Room & Achievements | done (uncompiled on Windows) | `Views/InboxTrophySettingsView.swift` | Daily Goals, Mode Milestones, Mobile Master OBJ progress. |
| S26 | Settings & Profile | done (uncompiled on Windows) | `Views/InboxTrophySettingsView.swift` | Control mode toggles, audio sliders (UI/prefs only; SFX files pending), Copy UID, Link Account. |
