# Architecture: Gridiron Classic Mobile (iOS Native Landscape Rebuild of MM15–MM16)

> **Scope note:** Personal, non-distributed nostalgia build modeled from [recon.md](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/recon.md) (including 27 reference frames in `replica/screens/`) and [features.csv](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/features.csv). Uses clean-room SwiftUI views, SceneKit/Metal 3D geometry, and a **100% local on-device SQLite database** (zero external server required). Real-money StoreKit IAP (`skip`) is omitted. If ever distributed publicly, run `/replica-brand` first to remove NFL/NFLPA trademarks.

## Stack

| layer | choice | why |
| --- | --- | --- |
| iOS app & UI | Swift 5.9 + SwiftUI (iOS 17+, locked Landscape `UIInterfaceOrientationLandscapeLeft/Right` + `requestGeometryUpdate`) | Native iPhone performance matching MM16's mode-accented gunmetal bars, horizontal card strips, `PLAYCALL` modals, and safe-area landscape layout. |
| 3D gameplay engine | SceneKit (`SCNView` + `SCNSceneRendererDelegate` 60fps loop) + procedural Metal/CoreGraphics turf & articulated player meshes | Smooth per-frame 60Hz 22-player simulation (OL/DL engagement, route ribbons on turf, `projectPoint` 2D pass icons, animated stride/tackle, fan-wedge swipe kick meter). |
| card & team media | Bundled `Assets.xcassets` (32 NFL crests/helmets + program frames) + `CardArtworkService` (cached public headshots w/ custom uniform/jersey-# fallback) | Ensures every player card and team tile displays crisp artwork offline and online without breaking or showing empty icons. |
| local database | On-device **SQLite3** (`libsqlite3` built into iOS, wrapped in `LocalSQLiteDatabase.swift`) | Zero-dependency, ACID-transactional local database on the user's iPhone (handles atomic AH bids, pack opens, stamina math, Save & Exit, and 1,000+ binder items without external cloud setup). |
| remote schema (optional) | Postgres/Supabase-compatible DDL in [schema.sql](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/schema.sql) | Preserves clean relational parity if cross-device sync or live multiplayer is ever enabled later via `/replica-backend`. |
| auth & profile | Local Profile + UID generator (`CREATE GUEST ACCOUNT` / optional local Apple/Facebook mock link) | Matches `S01b` `SELECT AN ACCOUNT` and `S02b` `ENTER A NAME` (14-char limit) immediately offline. |
| audio | `AVAudioEngine` + procedural/clean-room `.caf` UI, whistle, snap, tackle, and crowd SFX | Low-latency native audio controlled by `control_prefs` volume sliders. |
| payments & email | None (omitted per `features.csv` and local solo architecture) | No StoreKit IAP or external email server needed for personal offline iPhone play. |
| background simulation | In-app foreground/resume tick + lazy UTC timestamp evaluators (`BotMarketEngine`, `StaminaEngine`, `EventRotationEngine`) | Lazily settles expired auctions, posts AI market listings/bids, regenerates stamina, and rotates daily goals on resume/navigation with zero server cron required. |
| CI & sideloading | `XcodeGen` (`project.yml`) + GitHub Actions `macos-latest` (`ios-ipa.yml`) | Compiles from Windows-authored code with zero external SPM dependencies and outputs `GridironClassic-unsigned.ipa` for Sideloadly. |

One local SQLite database. Zero external dependencies. Zero microservices.

## Schema

Tables: **29** (see full relational DDL, constraints, indexes, and newly added recon columns `logo_asset_key`, `helmet_asset_key`, `jersey_number`, `era`, `portrait_asset_key`, `headshot_url`, `ribbon_tag`, `banner_art_key`, `min_level`, `star_rating` in [schema.sql](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/schema.sql)).

- **Access & Concurrency Model:** On-device SQLite runs all state mutations inside `BEGIN IMMEDIATE ... COMMIT` transactions through `GridironRepository` (never direct view mutation), ensuring atomic balance checks, pack rolls, Set slot locking, and AH bid/BIN settlements. (If paired with Supabase later, RLS + Postgres `SELECT FOR UPDATE` enforces identical rules.)
- **Hard constraints enforced in schema:**
  - `lineup_slots`: `unique (user_id, slot_key)` and `unique (player_instance_id)` (a card cannot occupy two of the 30 slots simultaneously).
  - `auction_listings`: partial unique index `idx_ah_one_active_player` prevents double-listing; `check (buy_now_price > start_price)` and `check (current_bid >= start_price)`.
  - `user_profiles`: `check (coins >= 0)`, `check (madden_cash >= 0)`, `check (stamina_current >= 0)`, `check (level between 1 and 50)`, `onboarding_step in ('enter_name','pick_team','starter_pack','intro_drill','complete')`.
  - `gameplan_slots`: `unique (user_id, slot_index)` and `unique (user_id, play_id)`.
  - `league_members`: `unique (user_id)` (one league per account).
  - `h2h_matches`: `check (player_a_id <> player_b_id)` and `check (drive_number between 1 and 6)`.

## Repository & Action API (Mapped by Flow)

Since the app uses a local on-device SQLite repository (`GridironRepository`), every route below represents a typed Swift repository method (with 1:1 signature parity for optional future HTTP/Supabase Edge Function sync).

### Flow F01 — Starting Splash, Onboarding & Profile (`S01`, `S01b`, `S02b`, `S02`, `S12b`, `S26`)

| method / action | does | caller | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `authSession(provider)` | Create/resume Guest or linked local `UserProfile` & UID | Splash (`S01b`) | `provider` | `{ profile, onboardingStep }` | F01 |
| `setDisplayName(name)` | Validate `1..14` chars (`S02b`) and advance to team select | Onboarding | `displayName` | `{ profile }` | F01 |
| `selectFavoriteTeam(teamId)` | Pick 1 of 32 NFL teams (`S02`), seed 30-slot squad & Welcome Pack | Onboarding | `teamAbbr` | `{ profile, welcomePack }` | F01 |
| `completeTutorialDrill(stats)` | Complete intro passing drill, award starter Coins/XP, unlock Map | Onboarding | `{ completions, yards }` | `{ profile, rewards }` | F01 |
| `updatePreferences(prefs)` | Save skill-button/swipe toggle, auto-sprint, camera, audio sliders | Settings (`S26`) | `ControlPreferences` | `{ profile }` | F01 |

### Flow F02 & F10 — Live Events, Stamina & Rewards (`S04`, `S05`, `S06`, `S24`, `S25`)

| method / action | does | caller | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `getLiveEvents()` | Return active/level-locked events (`min_level`, stars, timer) | Map / Carousel (`S05`/`S06`) | `()` | `{ events[], stamina }` | F02 |
| `startLiveEvent(eventId)` | Verify `level >= min_level` and atomically debit stamina | Pre-Game (`S06`) | `eventId` | `{ session, stamina }` | F02 |
| `completeLiveEvent(eventId, won, stats)` | Award 1st-win/repeat Coins, XP, Collectible/Pack, trigger Level-Up refill | Post-Game (`S24`) | `{ eventId, won, stats }` | `{ rewards, leveledUp, pack? }` | F02 |
| `refillStaminaWithCash()` | Debit 99 Cash to restore `stamina_current = stamina_max` | Pre-Game / Store (`S06`/`S11`) | `idempotencyKey` | `{ stamina, maddenCash }` | F10 |
| `getInboxAndNews()` / `claimInbox(id\|all)` | Load news & claim pending Coins/Cash/Packs into Binder | Inbox (`S04`) | `inboxItemId?` | `{ news[], claimed[] }` | F02 |
| `getAchievements()` / `claimAchievement(id)` | Track Daily, Gameplay, H2H, Season, & Mobile Master OBJ goals | Trophy Room (`S25`) | `achievementId` | `{ goals[], rewards }` | F02 |

### Flow F03 & F04 — My Team Lineup, Binder, Store & Sets (`S07`–`S12b`)

| method / action | does | caller | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `getLineup()` | Return 30 slots, effective boosted OVRs, active boosts, unit OVRs | Manage Lineup (`S07`) | `()` | `{ slots[], boosts[], ovrs }` | F03 |
| `swapLineupSlot(slotKey, instanceId)` | Swap bench card into slot and recalculate boosts/OVR | Inspector (`S08`) | `{ slotKey, instanceId }` | `{ slots[], ovrs }` | F03 |
| `updateBestLineup()` | Auto-slot highest OVR players across all 30 slots | Manage Lineup (`S07`) | `()` | `{ slots[], ovrs }` | F03 |
| `queryBinder(filters)` | Filter bench players, trophies, collectibles, quicksells | My Items (`S09`) | `{ tier?, pos?, era?, query? }` | `{ players[], collectibles[] }` | F03 |
| `quicksellItems(playerIds, collectibleIds)` | Bulk quicksell bench items inside one SQLite transaction | My Items (`S09`) | `{ playerIds[], colIds[] }` | `{ coinsEarned, balance }` | F03 |
| `getStorePacks()` | List Featured, Player Packs, Bundles with `0/N` limits & ribbons | Store (`S11`) | `()` | `{ packs[] }` | F03 |
| `openPack(packId, currency)` | Debit Coins/Cash, roll multi-era cards & trophies, return `HIGH` upgrade flags | Store / Pack (`S11`/`S12`) | `{ packId, useCash, key }` | `{ items[], upgradeIds }` | F03 |
| `getSets(category)` | List Recommended/Events/Upgrades/Players/Seasonal sets & progress | Sets Hub (`S10`) | `category` | `{ sets[], progress[] }` | F04 |
| `slotSetItem(setId, slotIdx, itemId)` | Slot dragged/tapped bench item into `SetDetail` grid (`S10b`) | Set Detail (`S10b`) | `{ setId, slotIdx, itemId }` | `{ progress }` | F04 |
| `unslotSetItem(setId, slotIdx)` | Return slotted item back to bench | Set Detail (`S10b`) | `{ setId, slotIdx }` | `{ progress }` | F04 |
| `claimSet(setId)` | Consume slotted items, enforce repeatable flag, grant reward Pack/Player | Set Detail (`S10b`) | `{ setId, key }` | `{ rewards, pack? }` | F04 |

### Flow F05 & F06 — Auction House (`S13`, `S14`, `S15`)

| method / action | does | caller | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `searchAuctions(filters)` | Multi-facet query over active & bot market listings | Auctions (`S13`) | `{ q?, pos?, tier?, minOvr?, maxBin? }` | `{ listings[] }` | F05 |
| `getMyAuctions(tab)` | Fetch `My Auctions` (selling/sold/expired) and `My Bids` | Auctions (`S13`) | `tab` | `{ listings[] }` | F05 |
| `postAuction(item, start, bin, hours)` | Validate auctionable bench item, escrow card, list for 4–24h | Sell (`S15`) | `{ itemId, start, bin, hours }` | `{ listing }` | F06 |
| `placeBid(listingId, amount)` | Atomic bid check, refund prior bidder, escrow bid | Bid Modal (`S14`) | `{ listingId, amount }` | `{ listing, coins }` | F05 |
| `buyNow(listingId)` | Atomic BIN purchase, close listing, award card to Binder | Bid Modal (`S14`) | `listingId` | `{ listing, item, coins }` | F05 |
| `claimAuction(listingId)` | Seller claims Coins (`floor(price * 0.90)`) or unsold card | My Auctions (`S14`) | `listingId` | `{ coins?, item? }` | F05/F06 |

### Flow F07 & F08 — Head-to-Head, Gameplan & Seasons (`S16`, `S16b`, `S17`, `S18`, `S21`–`S24`)

| method / action | does | caller | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `getGameplan()` / `saveGameplan(slots)` | Read/save 5 defensive counter plays for H2H/LvL | Strategy (`S17`) | `playIds[]` | `{ slots[] }` | F07 |
| `getH2HMap()` | Return opponent map pins, Rivals, Fans, Division, active games | H2H Map (`S16`) | `()` | `{ pins[], matches[], fans }` | F07 |
| `startH2HMatch(opponentId)` | Debit 1 Stamina, create 6-drive match & opponent Gameplan counters | Matchup Popup (`S16b`) | `opponentId` | `{ match }` | F07 |
| `submitH2HDrive(matchId, plays, pts)` | Record user drive, simulate opponent return drive, settle Fans/Division | Post-Drive (`S24`) | `{ matchId, plays[], pts }` | `{ match, fansDelta }` | F07 |
| `getSeasonCurrent()` / `startSeason()` | Load 16-game schedule + Playoffs/Super Bowl or begin next season | Seasons (`S18`) | `()` | `{ campaign, games[] }` | F08 |
| `saveSeasonSnapshot(game)` | Persist exact clock, score, yardline, down/dist, and Play Film (`Save & Exit`) | Pause (`S23`) | `SeasonGame` | `{ game }` | F08 |
| `completeSeasonGame(game, yards)` | Finalize game, advance week/Playoffs/Super Bowl, award Coins/Master | Post-Game (`S24`) | `{ game, passYds, rushYds }` | `{ campaign, rewards }` | F08 |

### Flow F09 — Leagues, Chat & LvL Tournaments (`S19`, `S20`)

| method / action | does | caller | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `getLeague()` / `joinOrCreateLeague(name)` | Load 4-tile Hub, Roster, League Masters, or create/join league | Leagues (`S19`) | `name` | `{ league }` | F09 |
| `postLeagueChat(body)` | Append chat message locally (with simulated teammate replies) | Chat (`S19`) | `body` | `{ messages[] }` | F09 |
| `spinTournament(type)` | Start 24h LvL War vs rival AI league or internal Championship | Leagues (`S19`) | `'lvl'\|'championship'` | `{ tournament }` | F09 |
| `submitLvLDrive(targetId, plays, pts)` | Record 1 of 3 drives against rival member, update LvL scoreboard | LvL (`S20`) | `{ targetId, plays[], pts }` | `{ tournament, rewards? }` | F09 |

### Webhooks & Scheduled / Lazy Background Evaluators

- **Webhooks in / out:** None (100% local SQLite offline runtime).
- **Local Evaluators (triggered on app launch, `scenePhase == .active`, and 15s foreground timer):**
  1. `settleExpiredAuctions()`: Transitions `expires_at <= now()` active listings to `sold`/`expired`.
  2. `runBotMarketMaker()`: Replenishes Bronze–Master multi-era listings up to 18 active lots and places realistic bids/BINs on user listings.
  3. `refreshStaminaAndDailyReset()`: Computes `stamina_current` from `now() - stamina_updated_at` and resets `daily` Trophy Room goals when UTC `YYYY-MM-DD` changes.
  4. `rotatePromoEvents()`: Refreshes expired Live Event timers on the US map/carousel.

## The parts that bite

- **Per-frame 3D rendering vs. SwiftUI state churn:** Never drive `SCNNode` positions through SwiftUI `@Published` 60 times/sec or `SCNTransaction`; step `FootballSimEngine` inside `SCNSceneRendererDelegate.renderer(_:updateAtTime:)` (`dt` clamped to `1/30s`) and project the 5 receiver screen positions (`SCNView.projectPoint`) onto lightweight `CGPoint` HUD bindings.
- **Card picture availability offline & online:** Bundling 32 team emblems, 3D helmet textures, and custom uniform/jersey-number portraits in `Assets.xcassets` ensures zero blank cards offline, while `CardArtworkService` safely caches optional online player photos on disk (`URLCache`).
- **Time zones & stamina math:** All SQLite timestamps are stored as UTC Unix epoch seconds (`REAL`/`INTEGER`), avoiding DST jumps in countdown timers (`03:50:53` AH, `20:21:42` Live Events, `10m` stamina regen).
- **Atomic SQLite mutations:** Wrap currency debits, AH bids/outbid refunds, Set claims, and Pack openings in `BEGIN IMMEDIATE ... COMMIT` transactions so rapid taps cannot duplicate items or drive Coins negative.
- **iPhone Landscape Safe Areas (Notch / Dynamic Island):** Lock `UISupportedInterfaceOrientations` to `LandscapeLeft`/`LandscapeRight` + `UIInterfaceOrientationLandscapeRight` + `requestGeometryUpdate`; let stadium/turf backdrops bleed edge-to-edge while keeping `[≡]`/`[←]`, Top Bar counters, and side rails inside horizontal safe-area insets.
- **Personal-use IP boundary:** All 32 NFL team emblems and multi-era rosters are strictly for personal, non-distributed use in your private repo; run `/replica-brand` before any public release.

## Build order

1. **Vertical slice (Landscape MM16 Shell + Card Art + 60fps 3D Drive):**
   - *Goal:* `S01`/`S01b` Splash -> `S02b`/`S02` Name & Team Pick -> `S12b` Welcome Pack -> `S07` Manage Lineup -> `S05`/`S06` Live Event -> `S21` `PLAYCALL` -> `S22` 60fps SceneKit 3D drill (turf route ribbons, projected `Y/X/B/A/LB` buttons, OL/DL engagement, animated run/tackle) -> `S24` `MY GAME REWARDS`.
   - *Tables:* `team_identities`, `user_profiles`, `player_templates`, `player_instances`, `lineup_slots`, `pack_definitions`, `pack_openings`, `live_events`, `live_event_completions`, `play_definitions`.
2. **Must-haves (by area from `features.csv`, full MM16 UI parity):**
   - *Local SQLite Layer & Card Artwork Pipeline:* `LocalSQLiteDatabase`, 32 team emblems, player portraits.
   - *My Team, Boosts & Binder (`S07`, `S07b`, `S07c`, `S08`, `S09`):* Staggered Offense/Defense/Special formation grids, flippable back-of-card stats, Card Compare, `VIEW ITEMS` horizontal/grid binder + bulk quicksell.
   - *Store, Pack Opening & Sets (`S10`, `S10b`, `S11`, `S12`):* Store corner-ribbon pack tiles, tap-to-rip & `HIGH` upgrade badges, Sets Hub progress bars & Set Detail 2×5 slot grid + bottom drag/tap bench tray.
   - *Auction House (`S13`, `S14`, `S15`):* Browse card strip, LED green timers, Search modal, Sell 10% tax calculator, atomic Bid/BIN + AI bot market maker.
   - *H2H, Gameplan & Seasons (`S16`, `S16b`, `S17`, `S18`, `S23`):* Crimson US H2H map + 4-button rail + Matchup Popup (`DRIVE 1/6 ○○○|○○○`), 5-slot Gameplan counters, 16-game Seasons Hub with facing helmets + Save & Exit.
   - *3D Gameplay Polish (`S21`, `S21b`, `S22`, `S23`, `S24`):* `PLAYCALL` category/2×3 route cards + bottom yardage ruler, fan-wedge swipe kicking meter (`SWIPE BALL TO KICK`), defensive `Switch Player` + `SKILL MOVE` + `BIG HIT` banners.
3. **Should-haves & Could-haves:**
   - News & Inbox (`S04`), Trophy Room (`S25`), Leagues 4-tile Hub & 2-column LvL Scoreboard (`S19`, `S20`), `AVAudioEngine` SFX (`S26`), dynamic promo schedules.
4. **Fixes from `/replica-entrepreneur`:**
   - Integrate economy/UX tuning once `/replica-entrepreneur` runs.
