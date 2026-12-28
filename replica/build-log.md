# Build Log — Gridiron Classic Mobile (v2 Visual & Engine Overhaul)

Date: 2026-12-28
Target: Native iOS 17+ Landscape (`ios/GridironClassic/`) compiled via GitHub Actions `macos-latest` (`XcodeGen` + `xcodebuild` -> `GridironClassic-unsigned.ipa` for Sideloadly).
Data layer: 100% On-Device SQLite3 (`Data/LocalSQLiteDatabase.swift`) with WAL persistence across restarts.

> **Windows Host Compilation Note:** Because Xcode and the iOS Simulator are macOS-only, Swift compilation of `ios/GridironClassic/` is verified by pushing to the user's private GitHub repo and running `.github/workflows/ios-ipa.yml` on `macos-latest`. Static symbol/brace audit completed on Windows (`0` unbalanced braces across 20 Swift files; `0` stale symbols).

## Screen Status (`S01`–`S26` v2 Rebuild)

| ID | Screen | Status | File(s) | Notes |
| --- | --- | --- | --- | --- |
| S01 | Splash & Account Link (`S01`/`S01b`) | done (uncompiled on Windows) | `Views/AppRootView.swift` | Outdoor stadium sky/turf splash, OBJ `#13` cover card, light-framed `SELECT AN ACCOUNT` modal. |
| S02 | Onboarding Name, 32-Team Strip & Welcome Pack (`S02b`/`S02`/`S12b`) | done (uncompiled on Windows) | `Views/AppRootView.swift` | `ENTER A NAME` (14 char), 2-row horizontal 32-team crest tiles, `WELCOME PACK` tap-to-reveal. |
| S03 | Home Hub, Mode Underlines & Trapezoid Drawer | done (uncompiled on Windows) | `Views/AppRootView.swift` | `MMTopResourceHUD` + 2pt mode underlines + `216pt` drawer with grab handle & white active gradient. |
| S04 | News & Inbox Modal | done (uncompiled on Windows) | `Views/InboxTrophySettingsView.swift` | Reward claiming & game news stored in SQLite3. |
| S05/S06 | Live Events Map & Horizontal Card Carousel | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | US map pins + elevated card carousel with star difficulty, level locks, and stamina `PLAY`. |
| S07 | My Team — Lineup Pitch | done (uncompiled on Windows) | `Views/LineupAndBinderView.swift` | Staggered 30-slot Offense/Defense/Special pitch with `MMPlayerCard` portraits & OVR boosts. |
| S08 | 3D Flippable Player Inspector & Swap | done (uncompiled on Windows) | `Views/LineupAndBinderView.swift` | 3D flip back view, side-by-side bench delta compare, quicksell, and Auction shortcut. |
| S09 | Item Binder (My Items) | done (uncompiled on Windows) | `Views/LineupAndBinderView.swift` | Dark-styled search field, tier filter bar, collectible quantities, bulk quicksell. |
| S10/S10b | Sets Hub & 2x5 Set Detail Modal | done (uncompiled on Windows) | `Views/StoreAndSetsView.swift` | 5 categories, `[↻] REPEATABLE`, `2x5` slot tray, opposing reward arrows, bench strip, `Auto Add`. |
| S11 | Store & Packs | done (uncompiled on Windows) | `Views/StoreAndSetsView.swift` | Corner `NEW`/`#1 ITEM` sashes, pack artwork, `[i]` modal, dual green/gold underline Cash/Coins buttons. |
| S12 | Pack Opening Sequence | done (uncompiled on Windows) | `Views/StoreAndSetsView.swift` | Tap-to-rip foil cards, `Reveal All`, green `HIGH` upgrade badges, `Update Team`, `Go To Sets`. |
| S13–S15 | Auction House (Browse, Search, Bid/BIN, Sell) | done (uncompiled on Windows) | `Views/AuctionHouseView.swift` | LED-green countdowns, `✓ ITEM SOLD`, dark-styled `SEARCH` & `SELL` modals, 10% tax payout. |
| S16/S16b | Head-to-Head Map & Matchup Popup | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | Crimson US map, 4-button action rail, light-framed Matchup Popup with facing `MMTeamHelmet`s. |
| S17 | Defensive Strategy / Gameplan | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | 5-slot MM16 play counter builder triggering `COUNTERED!` blitzes in H2H/LvL. |
| S18 | Seasons Mode Hub | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | 16-game schedule ticker, facing helmets, Playoffs, Super Bowl, Save & Exit support. |
| S19/S20 | Leagues Hub & 2-Column LvL Scoreboard | done (uncompiled on Windows) | `Views/LiveEventsAndModesView.swift` | 4-tile Hub, Rice/Smith/Hester trackers, 2-column LvL scoreboard, chat, spin tournament. |
| S21/S21b | Silver-Framed PLAYCALL Modal | done (uncompiled on Windows) | `Views/PlaybookAndGameplayView.swift` | `Suggested/Play Type/Formation` tabs, `FLIP`, 2x3 chalkboard route cards, yardage ruler & personnel strip. |
| S22 | 60fps SceneKit 3D Gameplay & Fan-Wedge Kicking | done (uncompiled on Windows) | `Engine/FootballSceneView.swift`, `Engine/FootballSimEngine.swift`, `Views/PlaybookAndGameplayView.swift` | `SCNSceneRendererDelegate` 60Hz loop, procedural 512x1024 turf, crowd stands, animated 3D players w/ jersey numbers, turf routes, projected 2D receiver buttons (`Y`/`X`/`B`/`A`/`LB`), `MMFanKickMeter`. |
| S23 | In-Game Pause & Play Film | done (uncompiled on Windows) | `Views/PlaybookAndGameplayView.swift` | Play-by-play film log + Season `Save & Exit` / Quit. |
| S24 | MY GAME REWARDS Post-Game Modal | done (uncompiled on Windows) | `Views/PlaybookAndGameplayView.swift` | Light-framed rewards card over yardage ruler + Level-Up stamina celebration. |
| S25 | Trophy Room & Achievements | done (uncompiled on Windows) | `Views/InboxTrophySettingsView.swift` | Collectibles showcase & claimable achievement goals. |
| S26 | Settings & SQLite Profile | done (uncompiled on Windows) | `Views/InboxTrophySettingsView.swift` | Control/audio prefs, coach rename, Local UID display (`gridiron_classic.sqlite`). |
