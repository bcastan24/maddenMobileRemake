# Architecture: Gridiron Classic Mobile (iOS Native Rebuild of Madden NFL Mobile 2015–2016)

> **Scope note:** Personal, non-distributed nostalgia build modeled from [recon.md](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/recon.md) and [features.csv](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/features.csv). Uses clean-room rebuilt 3D SceneKit geometry, SwiftUI views, and Swift simulation logic; real-money IAP billing (`skip`) is replaced by earned/sandboxed virtual Madden Cash. If ever distributed publicly, run `/replica-brand` first to remove NFL/NFLPA trademarks.
>
> **Authoring vs. Build Host note:** Source files, XcodeGen `project.yml`, Swift Package (`Package.swift`), and Supabase SQL/Edge Functions are authored on Windows. Compiling and running the iOS Simulator / `.ipa` requires macOS with Xcode 16+ (or a cloud macOS runner). A parallel `/design` landscape iPhone preview harness is maintained for local visual inspection on Windows.

## Stack

| layer | choice | why |
| --- | --- | --- |
| iOS app & UI | Swift 6 + SwiftUI (iOS 17+, locked Landscape `UIInterfaceOrientationMask.landscape`) | True native iPhone performance, safe-area landscape chrome, native haptics (`UIImpactFeedbackGenerator`), and zero web-wrapper lag. |
| 3D gameplay engine | SceneKit (`SCNView` + custom Metal surface/turf shaders) + 60Hz Swift fixed-timestep sim | Native 60fps 22-player 3D football on iPhone GPU with UIKit multi-touch pan/swipe recognizers for virtual stick, skill swipes, lead passing, and kick meter. |
| audio | `AVAudioEngine` + clean-room synthesized/royalty-free SFX | Low-latency snap, tackle, whistle, crowd roar, and UI click feedback controlled by `control_prefs`. |
| database | Postgres on Supabase (with `pg_trgm`) | Managed Postgres with row-level locking (`SELECT FOR UPDATE`), partial unique indexes, trigram player search, and `timestamptz` UTC scheduling. |
| iOS data client | `supabase-swift` (Auth, PostgREST, Realtime, Functions, Storage) | Official typed Swift SDK connecting directly to Supabase without an extra middle-tier web server. |
| server mutations | Supabase Edge Functions (TypeScript/Deno) + PL/pgSQL RPCs | Server-authoritative transactions for pack RNG, stamina math, AH atomic bids/BIN, Set claims, and H2H/LvL counter evaluation. |
| auth | Supabase Auth (Anonymous/Guest + Apple Sign In / Google OAuth) | Supports instant Guest start (`S01`) with UID generation and seamless account linking (`S26`). |
| realtime | Supabase Realtime (Postgres Changes + Broadcast) | Live League Chat (`S19`), Auction House outbid alerts (`S14`), and LvL scoreboard updates (`S20`). |
| payments | None (omitted per `features.csv`) | Real-money StoreKit IAP is skipped; Madden Cash is earned via milestones or sandboxed grants. |
| email | None for Guest/OAuth | Guest + Apple/Google Sign In requires zero transactional email at v1. |
| jobs | Supabase `pg_cron` + `pg_net` | Runs auction expiry, bot market maker, H2H/LvL 48h/24h timeouts, event rotation, and daily goal resets inside Postgres. |
| files | Bundle `.scn`/assets + Supabase Storage | Bundled low-poly jerseys/helmets/stadium meshes and clean-room card textures. |
| hosting & CI | Supabase Cloud + Xcode / Codemagic or GitHub Actions `macos-latest` | Managed backend on Supabase; native iOS builds via Xcode on Mac or macOS CI runner. |

One database. No microservices. Shared domain rules (OVR + boost formulas, division thresholds, stamina regen) live in pure Swift (`GridironCore` Swift Package) mirrored by server-side Postgres/Edge Function validation.

## Schema

Tables: **29**. See full DDL, constraints, indexes, and triggers in [schema.sql](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/schema.sql).

- **Access rules:** Postgres Row Level Security (RLS) is enabled on all 29 tables for authenticated `SELECT` isolation (`auth.uid()` -> `user_profiles.auth_user_id`), while **all state-changing mutations** (pack openings, coin/cash spend, lineup/set locks, AH bids/BIN, drive/game completions) execute exclusively inside Supabase Edge Functions / `SECURITY DEFINER` Postgres RPCs (`BEGIN ... SELECT FOR UPDATE ... COMMIT`) so clients can never spoof balances, odds, or ownership.
- **Hard constraints enforced in SQL:**
  - `lineup_slots`: `unique (user_id, slot_key)` and `unique (player_instance_id)` (a card cannot occupy two of the 30 slots at once).
  - `auction_listings`: partial unique index `idx_ah_one_active_player` prevents listing the same card twice; `check (buy_now_price > start_price)` and `check (current_bid >= start_price)`.
  - `user_profiles`: `check (coins >= 0)`, `check (madden_cash >= 0)`, `check (stamina_current >= 0)`, `check (level between 1 and 50)`.
  - `gameplan_slots`: `unique (user_id, slot_index)` and `unique (user_id, play_id)`.
  - `league_members`: `unique (user_id)` (one league per account).
  - `h2h_matches`: `check (player_a_id <> player_b_id)` and `check (drive_number between 1 and 6)`.

## API

Edge Functions live under `supabase/functions/*` and read-heavy queries use `supabase-swift` PostgREST with RLS + indexed views. Every route below is invoked via `supabase.functions.invoke(...)` (or REST `/functions/v1/...`) with the user's Supabase JWT.

### Flow F01 — Onboarding, Auth & Profile (`S01`, `S02`, `S26`)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `POST /functions/v1/auth-session` | Bootstrap or resume `user_profile` & UID on login/guest start | Authenticated (incl. Anonymous) | `{ displayName? }` | `{ profile, needsOnboarding }` | F01 |
| `POST /functions/v1/onboarding-team` | Pick favorite of 32 NFL teams, seed 30-slot starter squad & starter pack | Authenticated (`pick_team`) | `{ teamId }` | `{ profile, starterPackOpeningId }` | F01 |
| `POST /functions/v1/onboarding-tutorial` | Mark intro drill passed, award bonus Coins/XP, unlock Map/Hub | Authenticated (`intro_drill`) | `{ drillScore, telemetry }` | `{ profile, rewards }` | F01 |
| `PATCH /functions/v1/profile-prefs` | Update control mode, camera, audio toggles, or linked provider list | Authenticated | `{ controlPrefs }` | `{ profile }` | F01 |

### Flow F02 & F10 — Live Events, Stamina & Rewards (`S03`, `S04`, `S05`, `S06`, `S24`, `S25`)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /functions/v1/live-events` | List active & upcoming timed events + user's first-win status | Authenticated | `?program=` | `{ events[], stamina }` | F02 |
| `POST /functions/v1/live-event-start` | Atomically verify/deduct stamina and start a drill session token | Authenticated | `{ eventId }` | `{ sessionId, stamina, drillConfig }` | F02 |
| `POST /functions/v1/live-event-complete` | Validate drill outcome, grant first-win/repeat Coins, XP, Pack, Level-Up refill | Authenticated | `{ sessionId, eventId, won, stats }` | `{ rewards, leveledUp, stamina, packOpeningId? }` | F02 |
| `POST /functions/v1/stamina-refill` | Spend Madden Cash (99 Cash) to refill stamina to `stamina_max` | Authenticated | `{ idempotencyKey }` | `{ stamina, maddenCash }` | F10 |
| `GET /functions/v1/inbox` | Fetch News feed and unclaimed Inbox packs/coins/AH items | Authenticated | `{}` | `{ news[], inbox[] }` | F02 |
| `POST /functions/v1/inbox-claim` | Claim one or all unclaimed Inbox rewards into Binder/Coins | Authenticated | `{ inboxItemId? \| claimAll }` | `{ claimed[], updatedProfile }` | F02 |
| `GET /functions/v1/achievements` | Fetch Trophy Room Daily Goals, Mode Milestones, & Mobile Master progress | Authenticated | `{}` | `{ achievements[] }` | F02 |
| `POST /functions/v1/achievement-claim` | Claim completed achievement reward (Coins/Cash/Pack/Master card) | Authenticated | `{ achievementId, periodKey }` | `{ rewards, profile }` | F02 |

### Flow F03 & F04 — My Team Lineup, Binder, Store & Sets (`S07`–`S12`)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /functions/v1/team-lineup` | Return 30 slotted players, effective boosted stats, and Team/Off/Def/ST OVR | Authenticated | `{}` | `{ slots[], boosts[], ovrs }` | F03 |
| `POST /functions/v1/team-swap` | Swap a bench `player_instance` into a valid slot; recalculate boosts & OVR | Authenticated | `{ slotKey, playerInstanceId }` | `{ slots[], ovrs }` | F03 |
| `POST /functions/v1/team-best-lineup` | Run Best Lineup optimizer across all owned players & recompute OVR | Authenticated | `{}` | `{ slots[], ovrs, changedCount }` | F03 |
| `GET /functions/v1/items-binder` | Filter unslotted players, trophies, collectibles, and quicksells | Authenticated | `?type=&tier=&pos=&team=&q=` | `{ players[], collectibles[] }` | F03 |
| `POST /functions/v1/items-quicksell` | Bulk quicksell bench players/collectibles for Coins inside one transaction | Authenticated | `{ playerIds[], collectibles[] }` | `{ coinsEarned, newBalance }` | F03 |
| `GET /functions/v1/store-packs` | List active Coin & Madden Cash packs with remaining user purchase limits | Authenticated | `{}` | `{ packs[] }` | F03 |
| `POST /functions/v1/store-open-pack` | Debit Coins/Cash (idempotent), roll weighted cards, create instances/pack log | Authenticated | `{ packId, currency, idempotencyKey }` | `{ packOpeningId, items[] }` | F03 |
| `POST /functions/v1/store-pack-ack` | Mark pack reveal animation completed (safety flag against mid-pack drops) | Authenticated | `{ packOpeningId }` | `{ ok: true }` | F03 |
| `GET /functions/v1/sets` | List Sets by category with user's `set_progress` and cooldowns | Authenticated | `?category=` | `{ sets[] }` | F04 |
| `POST /functions/v1/set-slot` | Slot eligible bench item (or `autoAdd: true` to fill all available slots) | Authenticated | `{ setId, slotIndex?, itemId?, autoAdd? }` | `{ progress }` | F04 |
| `POST /functions/v1/set-unslot` | Return slotted item from an incomplete Set back to Binder | Authenticated | `{ setId, slotIndex }` | `{ progress }` | F04 |
| `POST /functions/v1/set-claim` | Consume slotted items, enforce cooldown, grant reward Pack/Player/Coins | Authenticated | `{ setId, idempotencyKey }` | `{ rewards, packOpeningId? }` | F04 |

### Flow F05 & F06 — Auction House (`S13`, `S14`, `S15`)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /functions/v1/auctions-search` | Multi-facet search across active listings (Name, Pos, Team, Tier, OVR, Price) | Authenticated | `?q=&pos=&team=&tier=&minOvr=&maxPrice=&cursor=` | `{ listings[], nextCursor }` | F05 |
| `GET /functions/v1/auctions-mine` | Return user's Active Bids, Active Selling, Sold, and Expired listings | Authenticated | `?tab=` | `{ listings[] }` | F05 |
| `POST /functions/v1/auction-post` | Validate auctionable bench item, escrow item, list for 4h/8h/12h/24h | Authenticated | `{ itemType, itemId, startPrice, buyNowPrice?, durationHours }` | `{ listing }` | F06 |
| `POST /functions/v1/auction-bid` | Atomic `FOR UPDATE` bid: validate increment, refund prior bidder, escrow new bid | Authenticated | `{ listingId, amount, idempotencyKey }` | `{ listing, newBalance }` | F05 |
| `POST /functions/v1/auction-buy-now` | Atomic `FOR UPDATE` BIN: close listing, escrow 90% payout for seller, award item | Authenticated | `{ listingId, idempotencyKey }` | `{ listing, item, newBalance }` | F05 |
| `POST /functions/v1/auction-claim` | Seller claims Coins (net 10% tax) or unsold item; Winner claims won item | Authenticated | `{ listingId }` | `{ coinsAwarded?, itemAwarded? }` | F05/F06 |

### Flow F07 & F08 — Head-to-Head, Gameplan & Seasons (`S16`, `S17`, `S18`, `S21`–`S24`)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /functions/v1/gameplan` | Fetch user's 5 defensive play counter slots and eligible playbook plays | Authenticated | `{}` | `{ slots[], plays[] }` | F07 |
| `PUT /functions/v1/gameplan` | Save defensive play counters for H2H & LvL drives | Authenticated | `{ slots: [{ slotIndex, playId }] }` | `{ slots[] }` | F07 |
| `GET /functions/v1/h2h-map` | Load active matches, opponent pins (real + AI backfill), division & fans | Authenticated | `{}` | `{ matches[], opponents[], division, fans }` | F07 |
| `POST /functions/v1/h2h-matchmake` | Start a 3-drive async match against selected opponent or AI ghost | Authenticated | `{ opponentUserId }` | `{ match, opponentGameplanHash }` | F07 |
| `POST /functions/v1/h2h-drive` | Submit played H2H drive, evaluate counters, advance turn/match | Authenticated | `{ matchId, plays[], pointsScored, stats }` | `{ match, driveRecord, fansDelta?, rewards? }` | F07 |
| `POST /functions/v1/h2h-forfeit` | Forfeit active match and settle fan stakes | Authenticated | `{ matchId }` | `{ match, fansDelta }` | F07 |
| `GET /functions/v1/season-current` | Load current 16-game Season campaign, W-L record, schedule & saved game | Authenticated | `{}` | `{ campaign, games[] }` | F08 |
| `POST /functions/v1/season-start` | Start a new Season (after completing or missing playoffs in prior season) | Authenticated | `{}` | `{ campaign, games[] }` | F08 |
| `POST /functions/v1/season-game-save` | Persist Save & Exit mid-quarter snapshot (clock, score, down/dist, yardline) | Authenticated | `{ gameId, quarter, clockSeconds, userScore, cpuScore, ballYardline, down, yardsToGo, possession, gameStateJson }` | `{ game }` | F08 |
| `POST /functions/v1/season-game-complete` | Finalize game, advance week/Playoffs/Super Bowl, award Coins/XP/collectible | Authenticated | `{ gameId, userScore, cpuScore, passingYards, rushingYards }` | `{ game, campaign, rewards }` | F08 |

### Flow F09 — Leagues, Chat & LvL Tournaments (`S19`, `S20`)

| method path | does | who | input | output | flow |
| --- | --- | --- | --- | --- | --- |
| `GET /functions/v1/leagues` | Search leagues or load user's current League, roster & achievements | Authenticated | `?q=` | `{ myLeague?, members[], achievements[], searchResults[] }` | F09 |
| `POST /functions/v1/league-create` | Create a new League and assign creator as `commissioner` | Authenticated | `{ name, description, badgeId, minOvr, minFans, isOpen }` | `{ league }` | F09 |
| `POST /functions/v1/league-join` | Join an open league (validating OVR/Fan minimums and 1-league limit) | Authenticated | `{ leagueId }` | `{ member }` | F09 |
| `POST /functions/v1/league-member-role` | Promote/demote admin or kick member | Commissioner / Admin | `{ leagueId, userId, action }` | `{ ok: true }` | F09 |
| `POST /functions/v1/league-chat` | Post chat message (rate-limited) and broadcast via Supabase Realtime | League Member | `{ leagueId, body }` | `{ message }` | F09 |
| `POST /functions/v1/tournament-spin` | Matchmake an LvL tournament against a rival (or AI bot league) or Championship | Commissioner / Admin | `{ leagueId, type }` | `{ tournament }` | F09 |
| `POST /functions/v1/tournament-drive` | Submit 1 of 3 LvL/Championship drives against a rival member's defense/gameplan | League Member | `{ tournamentId, defenseUserId, plays[], pointsScored, stats }` | `{ tournament, driveRecord }` | F09 |

### Webhooks & Scheduled Jobs

- **Webhooks in / out:** None (real-money StoreKit IAP and transactional email are omitted; auth relies on Supabase Auth JWTs).
- **Jobs (`pg_cron` inside Supabase Postgres):**
  1. `expire-auctions` (`* * * * *`, every 1 min): Atomically transitions `expires_at <= now()` active listings to `sold` or `expired` and inserts Inbox alerts.
  2. `bot-market-maker` (`*/5 * * * *`, every 5 min): Seeds AI Auction House listings across Bronze–Elite tiers and places realistic bids on user listings.
  3. `expire-h2h-and-lvl` (`*/15 * * * *`, every 15 min): Resolves H2H matches past `turn_expires_at` (48h forfeit) and finalizes finished 24h LvL tournaments.
  4. `rotate-live-events` (`0 * * * *`, hourly): Activates scheduled promo Live Events and rotates daily warmups.
  5. `reset-daily-goals` (`0 0 * * *`, daily 00:00 UTC): Rolls over `YYYY-MM-DD` `period_key` for Trophy Room daily goals.

## The parts that bite

- **Time zones & DST:** All timers (`expires_at`, `starts_at`, `ends_at`, `stamina_updated_at`, `turn_expires_at`) are `timestamptz` in UTC. Stamina regeneration is computed lazily from server `now() - stamina_updated_at`.
- **Idempotency:** Pack openings, stamina refills, Set claims, and AH bids/BIN require a client-generated UUID `idempotencyKey` to prevent double-charges on cellular handoffs.
- **Race conditions:** Auction sniping uses `SELECT ... FROM auction_listings WHERE id = $1 FOR UPDATE`; Set slotting and AH posting verify `status = 'bench'` under row lock.
- **Rate limits:** Edge Functions enforce per-user sliding limits on AH refresh/search, League chat, and pack opens.
- **File size limits:** Clean-room SceneKit `.scn` low-poly stadium/player assets, card frames, and compressed `.caf`/`.m4a` SFX keep the iOS app bundle under ~45 MB.
- **Search:** Auction House filters use `pg_trgm` on `item_name` plus composite partial indexes for sub-50ms pagination.
- **Realtime:** League chat and AH outbid alerts subscribe via `supabase-swift` Realtime channels scoped by RLS, with foreground-resume resync on `scenePhase == .active`.
- **Offline & mid-game persistence:** Seasons Save & Exit snapshots exact quarter, clock, down, distance, and play film locally in `UserDefaults`/SQLite AND syncs to `season_games.game_state_json`. Pack openings write `pending_reveal` immediately on debit so app backgrounding/crashes still grant items via Inbox/Binder.
- **3D simulation trust boundary:** SceneKit + 60Hz Swift physics runs locally on the iPhone for zero-latency touch controls; Edge Functions validate stamina tokens, Gameplan counters, plausible yardage/clock bounds, and own all currency, XP, OVR, and pack RNG writes.
- **iOS landscape & safe areas:** App `Info.plist` restricts `UISupportedInterfaceOrientations` to `UIInterfaceOrientationLandscapeLeft` and `UIInterfaceOrientationLandscapeRight`; Notch/Dynamic Island insets keep HUD chrome inside horizontal safe margins while stadium backgrounds bleed edge-to-edge.
- **Personal-use IP & GDPR deletion:** User data cascades cleanly from `user_profiles` (`on delete cascade`). Per [recon.md](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/recon.md), NFL team/player data is strictly for private, non-distributed use; `/replica-brand` must run before any public distribution.

## Build order

1. **Vertical slice (Core loop end-to-end, landscape iPhone):**
   - *Goal:* Guest login -> pick favorite team -> open Starter Pack -> inspect 30-slot `MANAGE LINEUP` -> launch Live Event from US Map -> play 1-drive SceneKit 3D drill -> earn Coins/XP -> see top gunmetal HUD update.
   - *Screens:* `S01`, `S02`, `S05`, `S06`, `S07`, `S12`, `S21`, `S22`, `S24`.
   - *Tables:* `team_identities`, `user_profiles`, `player_templates`, `player_instances`, `lineup_slots`, `pack_definitions`, `pack_openings`, `live_events`, `live_event_completions`, `play_definitions`.
   - *Functions:* `auth-session`, `onboarding-team`, `onboarding-tutorial`, `live-events`, `live-event-start`, `live-event-complete`, `team-lineup`, `team-best-lineup`.

2. **Must-haves (by area from `features.csv`):**
   - *My Team, Boosts & Binder (`S08`, `S09`):* `collectible_templates`, `collectible_items`; `items-binder`, `items-quicksell`, `team-swap`, plus `OVRBoostEngine.swift`.
   - *Store, Packs & Sets (`S10`, `S11`, `S12`):* `set_definitions`, `set_progress`; `store-packs`, `store-open-pack`, `sets`, `set-slot`, `set-unslot`, `set-claim`, `stamina-refill`.
   - *Auction House (`S13`, `S14`, `S15`):* `auction_listings`, `auction_bids`; `auctions-search`, `auctions-mine`, `auction-post`, `auction-bid`, `auction-buy-now`, `auction-claim`, plus `expire-auctions` cron.
   - *3D Gameplay & Touch Controls (`S21`, `S22`, `S24`, `S26`):* Full 22-player SceneKit offense/defense/ST rules, virtual thumbstick, Skill Move button/swipe recognizer, tap/drag lead passing, kicking meter, `profile-prefs`.
   - *Seasons Mode (`S18`, `S23`):* `season_campaigns`, `season_games`; `season-current`, `season-start`, `season-game-save` (Save & Exit), `season-game-complete`.
   - *Async H2H & Gameplan (`S16`, `S17`):* `gameplan_slots`, `h2h_matches`, `drive_records`; `gameplan`, `h2h-map`, `h2h-matchmake`, `h2h-drive`, `h2h-forfeit`.

3. **Should-haves, then Could-haves:**
   - *Should-haves:* News & Inbox (`S04`, `inbox_items`, `inbox*`), Trophy currency & Trophy Room (`S25`, `achievement_definitions`, `user_achievements`, `achievements*`), H2H Divisions ladder, Leagues & LvL Tournaments (`S19`, `S20`, `leagues*`, `tournament*`), Pre-snap Audibles/Play Flip & In-Game Pause Drive Film (`S23`), Bot AH & AI Opponent Backfill (`bot-market-maker` cron).
   - *Could-haves:* Card Compare stat diff (`S08`), Audio SFX/Crowd toggles (`S26`), League Achievements (`league_achievements` for 99 OVR Rice/Smith/Hester), Dynamic Seasonal Promo Calendar (`rotate-live-events` cron).

4. **Fixes from `/replica-entrepreneur`:**
   - Placeholder milestone to integrate UX/economy pain-point fixes once `/replica-entrepreneur` runs.
