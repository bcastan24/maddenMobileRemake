# Test plan: Gridiron Classic Mobile (iOS SwiftUI + SceneKit)

Build: `ios/GridironClassic/` (Swift 5.9, iOS 17.0+ landscape, local SQLite3)
Date: 2026-12-28
Env: Compiled via `.github/workflows/ios-ipa.yml` (`Xcode 26.6`, `macos-latest`) -> Sideloadly iPhone test

> **Scope Note:** Because this target is a native iOS (`SwiftUI` + `SceneKit` + `SQLite3`) `.ipa` rather than a web app, automated Playwright DOM specs cannot drive the iOS binary directly. Compilation/static checks run via GitHub Actions `xcodebuild archive` and Windows static checks, while runtime QA (`F01`–`F10`) runs as a device click-through checklist on iPhone via Sideloadly.

| case | flow | type | steps | expected | auto | result |
| --- | --- | --- | --- | --- | --- | --- |
| F01-H1 | First-time onboarding & team pick | happy | Launch app -> `TAP TO PLAY` -> enter 10-char name -> pick team (e.g. `KC`) -> tap `WELCOME PACK` -> `START DRILL` -> complete 2 passes -> `CONTINUE` | User lands on `LIVE EVENTS` map with `MMTopResourceHUD`, 30 starter players on lineup, SQLite save persisted | manual (iOS) | |
| F01-E1 | Interrupted onboarding / empty name | edge | Leave name empty and tap `CONTINUE`, or force-quit on team pick and relaunch | Defaults safely to `GRIDIRON_16`; relaunch resumes at exact `onboardingStep` | manual (iOS) | |
| F01-E2 | Very long name (>14 chars) | edge | Type 22 characters + emoji in `ENTER A NAME` | Clamped cleanly at 14 characters; no HUD overflow in sidebar/header | manual (iOS) | |
| F02-H1 | Play a Live Event & claim reward | happy | Open `LIVE EVENTS` -> tap `Daily Warm-Up` -> `PLAY` (3 Stamina) -> run plays -> win -> `CONTINUE` | Stamina deducts 3, 1st-win Coins/XP/Collectible/Pro Pack awarded, checkmark appears on map pin | manual (iOS) | |
| F02-E1 | Insufficient stamina / level lock | edge | Tap `NFL Domination` at Level 1 (`minLevel: 3`) or tap `PLAY` with 0 stamina | Button disabled with `LOCKED LV 3` or insufficient stamina; tapping stamina pill opens 100 Cash refill modal | manual (iOS) | |
| F02-N1 | Live Event drill failed | negative | Throw 4 incomplete/turnover plays in `Passing Drill` | `LOSS` banner in `MY GAME REWARDS`, small participation XP/Coins only, no win pack | manual (iOS) | |
| F03-H1 | Open Pro Pack & equip upgrade | happy | Open `STORE` -> buy `Pro Pack` (`7,500 Coins`) -> tap cards / `REVEAL ALL` -> `UPDATE TEAM` | Revealed cards show artwork + `HIGH` green badge when better than starter; `Best Lineup` equips upgrades on `MY TEAM` | manual (iOS) | |
| F03-E1 | Double-tap reveal & insufficient coins | edge | Tap an already-revealed card twice in `PackOpeningOverlayView`; test unaffordable button | Double-tap idempotent (`_ = revealedIndices.insert`); unaffordable coin/cash buttons show red underline & disabled | compile/manual | |
| F04-H1 | Complete a Set (`Bronze Trophy Upgrade`) | happy | Open `SETS` -> `Upgrades` -> open `Bronze Trophy Upgrade` -> `AUTO ADD` -> `CLAIM` | 5 Bronze Trophies consumed -> 1 Silver Trophy + 1,500 Coins granted (`SAVE` persisted) | manual (iOS) | |
| F04-E1 | Unslot item & claim empty set | edge | Tap filled slot to unslot back to bench; check `CLAIM` button disabled when `< total` | Unslotted item returns to bench/collectibles; `CLAIM` remains disabled until all slots filled | manual (iOS) | |
| F05-H1 | Browse, search & BIN in Auction House | happy | Open `AUCTIONS` -> `SEARCH` (`Min OVR 80`, `Elite`) -> `APPLY` -> tap `BUY` | Coin balance deducts BIN price, player added to bench in `MY ITEMS` | manual (iOS) | |
| F05-E1 | Outbid / bid validation | edge | Bid below minimum (`< startPrice` or `>= buyNowPrice`) | Bid button disabled or rejected cleanly without Coin loss | manual (iOS) | |
| F06-H1 | Post Auction & claim payout minus 10% tax | happy | Tap `SELL PLAYER` -> select auctionable bench card -> set Start `1500` BIN `3500` `4H` -> `POST` | Card moves out of bench to `My Auctions`; claiming a sold lot awards 90% of final bid (`10%` tax) | manual (iOS) | |
| F06-N1 | Non-auctionable card blocked | negative | Check `SELL PLAYER` tray with only non-auctionable starter bronze players | Starter bronze players excluded from auctionable sell list | manual (iOS) | |
| F07-H1 | Set Gameplan counters & play H2H drive | happy | Open `GAMEPLAN` -> arm 5 plays -> open `HEAD TO HEAD` -> tap rival pin -> `PLAY` (`🔥 1`) | Matchup Popup shows facing helmets, OVR/LV & drive pips; countered opponent plays show `COUNTERED!` blitz | manual (iOS) | |
| F08-H1 | Advance 16-game Season + Save & Exit | happy | Open `SEASON` -> `KICKOFF SEASON 1` -> `PLAY GAME` -> run play -> Pause (`||`) -> `SAVE & EXIT` -> `RESUME` | Game resumes at exact quarter, clock, score, yardline, down & distance across relaunch | manual (iOS) | |
| F09-H1 | Create League, chat & spin LvL tournament | happy | Open `LEAGUES` -> Create League -> send chat message -> `LvL` -> `SPIN LvL TOURNAMENT` -> `PLAY LvL DRIVE` | Chat message persists, 2-column LvL scoreboard updates user league score & decrements `3 LEFT` drives | manual (iOS) | |
| F10-H1 | Kicking wedge swipe & stamina refill | happy | Launch `Clutch Kicking Clinic` -> select `Field Goal` -> drag to aim `-26..+26°` -> swipe up -> win | Upward swipe fills `MMFanKickMeter` power & awards 3 pts (`IT'S GOOD!`) when aligned & powered | manual (iOS) | |
