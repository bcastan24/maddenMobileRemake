# Recon map: Madden NFL Mobile — 2015–2016 Era (MM15 & MM16 Blended) (iOS)

Scope: Full Game Scope — Ultimate Team meta (Home Hub, Live Events, 30-slot My Team Lineup, Sets, Store/Packs, Auction House, Leagues/LvL, Head-to-Head, 16-game Seasons + Super Bowl) plus real-time 3D on-field football gameplay, playbook, and touch/gesture controls.
For: Personal, non-distributed nostalgia project (includes 32 NFL teams and NFL player rosters via clean-room/public data, never shipped).
Date: 2026-12-28

## Sources

| # | source | URL | notes |
| --- | --- | --- | --- |
| 1 | Wikipedia — Madden NFL Mobile | https://en.wikipedia.org/wiki/Madden_NFL_Mobile | Launch history (Aug 2014), annual season structure, core modes (MUT, Seasons, H2H, Live Events, Leagues). |
| 2 | EA Help — Madden NFL Mobile | https://help.ea.com/ | Account linking (Facebook, Game Center, EA ID), User ID recovery, IAP restore, iOS 7–9 support behavior. |
| 3 | Muthead — Madden Mobile Forums | https://www.muthead.com/forums/madden-nfl-mobile | Lineup OVR weights, stat boosting hierarchy, Auction House mechanics, promo & set guides. |
| 4 | Reddit — r/MaddenMobileForums | https://www.reddit.com/r/MaddenMobileForums/ | MM15/MM16 community archives: 30-slot lineup, H2H 10M fan Hall of Fame grind, Gameplan counters, touch controls, stamina regen. |
| 5 | Fandom — Madden Mobile 16 Search | https://www.fandom.com/?s=Madden+Mobile+16 | Program archives (Domination, Gauntlet, Ultimate Freeze, Road to the Playoffs, Mobile Master OBJ, League Masters). |
| 6 | YouTube Walkthrough Archives | https://www.youtube.com/results?search_query=madden+mobile+16+gameplay+pack+opening+auction+house | Screen-by-screen flow verification for Pro Pack openings, AH bidding/BIN, Live Events map, and 3D drive controls. |

## Core loop

Earn Coins, Stamina, Collectibles, and Fans through Live Events, asynchronous Head-to-Head drives, Leagues, and Seasons to open Packs, complete Sets, and trade on the Auction House—upgrading a 30-slot NFL Ultimate Team lineup and team OVR to conquer tougher matchups.

## Screens

| ID | screen | route / how to reach | purpose | key components | states seen |
| --- | --- | --- | --- | --- | --- |
| S01 | Splash & Account Link | App cold launch | Authenticate session, load team profile, display UID | Logo splash, Login buttons (Guest / Facebook / Game Center / EA ID), UID footer, loading progress bar | loading, unauthenticated, linked, network error |
| S02 | Onboarding Tutorial & Team Pick | First launch after S01 | Pick favorite of 32 NFL teams, receive starter squad, complete intro drill | 32-team crest grid, starter pack reveal, guided drill overlay | empty, team selected, tutorial active |
| S03 | Home Hub & Persistent Shell | Root screen after login | Central launchpad for all modes and persistent resource HUD | Top Resource Bar (Level/XP, Stamina `cur/max` + timer, Coins, Madden Cash, Team OVR), Slide-out Hamburger Sidebar Drawer, Featured Promo Carousel, Quick Mode Tiles | loading, default, low stamina, promo active |
| S04 | News & Inbox Modal | Bell/News button in S03 | View promo announcements, maintenance notes, and claim pending rewards/alerts | Tabbed feed (News, Inbox), reward claim cards, "Claim All" CTA | empty, unread badges, claimed |
| S05 | Live Events Map | Sidebar / Play -> Live Events | Browse rotating daily and promo solo challenges on a visual map | Interactive US/stadium map, timed event pins (stamina cost, timer, checkmark), active promo banner, energy bar | active events, locked/expired, promo takeover |
| S06 | Live Event Pre-Game Modal | Tap event pin on S05 | Inspect challenge rules, stamina cost, and rewards before kickoff | Event title/desc, difficulty badge, stamina cost pill, reward preview icons, "Play" CTA, Stamina Refill trigger | affordable, insufficient stamina, completed |
| S07 | My Team — Lineup | Sidebar -> My Team | View and optimize 30-slot roster (12 Off, 14 Def, 4 ST) and Team OVR | Off/Def/ST sub-tabs, Team OVR/Off/Def/ST summary, Active Boosts summary, "Update Team / Best Lineup" button, positional slot cards | unfilled slots, filled, boosted, comparison active |
| S08 | Player Item Inspector & Swap | Tap slot in S07 or card anywhere | Inspect front/back card stats, boosts, and swap with bench candidates | Flippable Card (art, tier frame, OVR, team, position), stat bars (`SPD`, `STR`, `AGI`, `AWR`, etc.), Bench candidate list, Swap / Quicksell / Post Auction CTAs | front view, stats back view, no bench alt, comparing |
| S09 | Item Binder (My Items) | Sidebar / My Team -> My Items | Manage unslotted players, trophies, collectibles, and quicksells | Filter bar (Type, Tier, Position, Team), grid of owned items, multi-select Quicksell, "Add to Set" shortcut | empty, filtered, multi-select |
| S10 | Sets Hub & Set Detail | Sidebar -> Sets | Trade players, trophies, and collectibles for upgraded cards and packs | Category tabs (Upgrades, Team Sets, Legends, Live Events, Seasonal, Mobile Master), set progress cards, slot grid, "Auto Add" & "Claim" CTAs | empty slots, partial, ready to claim, non-repeatable completed |
| S11 | Store & Packs | Sidebar / Top `+` -> Store | Purchase card packs with Coins or Madden Cash, bundles, and refills | Category tabs (Featured, Packs, Bundles, Madden Cash, Refills), Pro Pack (7,500 Coins / 150 Cash) & promo pack cards, purchase confirmation modal | default, insufficient funds, IAP pending/error |
| S12 | Pack Opening Sequence | After pack purchase or Set/Event claim | Interactive card reveal experience | Foil pack tear animation, stacked card deck, tier glow (Bronze/Silver/Gold/Elite), "Flip All", inline "Update Team" / "Quicksell" actions | sealed, flipping, all revealed, duplicate handling |
| S13 | Auction House — Browse & Search | Sidebar -> Auctions | Search and filter player-listed cards and collectibles | Search filter modal (Name, Position, Team, Tier, OVR min/max, Price min/max, Item Type), horizontal card strip, Bid / Buy Now price labels, countdown timer, Refresh button | empty query, results loaded, no matches, expired card |
| S14 | Auction House — Bid, BIN & My Auctions | Tap listing in S13 or My Bids/My Auctions tabs | Place bids, execute Buy It Now, manage own active/sold/expired listings | Card preview, Bid increment input, Buy Now button, Outbid status badge, Claim Coins (net of 10% tax) / Claim Unsold button | winning, outbid, won/claimable, sold, expired |
| S15 | Auction House — Post Auction | "Sell" tab in S13 or "Post" in S08/S09 | List an owned auctionable card on the market | Selected item preview, Start Price input, Buy Now Price input, Duration selector (`4h`, `8h`, `12h`, `24h`), 10% tax net-payout calculator | draft, invalid price, posted, non-auctionable blocked |
| S16 | Head-to-Head (H2H) Hub & Map | Play -> Head to Head | Find asynchronous opponents, track Division/Fans, and manage active drives | Division badge (Rookie III -> Hall of Fame @ 10M Fans), Fan counter, Map of opponent pins, Active Matches list (Your Turn / Waiting / History), Drive Film modal | no active games, your turn, waiting on opponent, promoted/demoted |
| S17 | Defensive Strategy / Gameplan | S07 / S16 -> Gameplan (MM16) | Slot defensive play counters to stop opponent money plays in H2H/LvL | Play Counter slots, Play selector list (Run, Short Pass, Long Pass, PA), Countered frequency/film breakdown | unslotted, full gameplan, play-list modal |
| S18 | Seasons Mode Hub | Play -> Seasons | Play 16-game single-player NFL schedule through Playoffs and Super Bowl | Current Season #, W-L standing, 16-week opponent schedule strip, Playoff/Super Bowl bracket, Season stats, "Play Next Game" CTA | pre-season, mid-season, playoffs, Super Bowl win |
| S19 | Leagues Hub | Sidebar -> Leagues | Join/manage a League, chat, request drives, and track League Masters | League Search/Create form, League Chat feed, Member Roster (OVR, Fans, Role), League Achievement progress bars (Rice/Smith/Hester) | no league, member view, commissioner admin, chat offline |
| S20 | League vs. League (LvL) & Championships | S19 -> Tournaments / Championships | Play 3-drive LvL wars against rival leagues and internal League Championships | Active LvL matchup scoreboard, Opponent roster targets, Drive counter (`0/3`), Internal Championship bracket | no active tourney, matchup active, results summary |
| S21 | On-Field Playbook Overlay | Pre-snap inside match / drill | Select offensive, defensive, or special teams play | Formation / Play Type tabs (Run, Short Pass, Long Pass, PA, Special Teams), Play diagram cards (routes/assignments), Counter warning badge, Score/Clock/Down HUD | normal, red zone, 4th down/ST, countered feedback |
| S22 | On-Field 3D Football Gameplay | Active play after S21 | Real-time 3D football play execution via touch & virtual controls | 3D field/stadium view, Left virtual thumbstick, Right Skill Move pad (Truck/Juke/Spin/Hurdle/Stiff Arm) or swipe zones, Receiver icon buttons (tap/hold/swipe lead), Pre-snap Flip/Audible, Kicking meter | pre-snap, live play (QB/runner/defense), kicking meter, drill target overlay |
| S23 | In-Game Pause & Play Film | Pause icon in S21/S22 | Pause match, inspect drive log/box score, or save & exit | Resume, Play-by-Play Film list, Game Stats table, Settings shortcut, Save & Exit / Forfeit | paused, viewing film, confirm forfeit |
| S24 | Post-Game / Post-Drive Summary | End of match, drive, or live event | Award Fans, Coins, XP, handle Level-Up Stamina Refill, and drop packs | Win/Loss/Complete banner, Stat summary, Fans delta, Coins/XP progress bar, Level-Up Stamina Refill popup, Reward Pack button | drill pass/fail, drive complete, game win/loss, level up |
| S25 | Trophy Room & Achievements | Sidebar -> Trophy Room / Achievements | Track account milestones, daily goals, and Mobile Master OBJ progress | Category tabs (Daily, Gameplay, H2H, Seasons, Leagues, Master), progress bars, Claim Reward buttons | in progress, claimable, completed |
| S26 | Settings & Profile | Gear icon in S03 | Configure controls, audio, account linking, and inspect UID | SFX/Music sliders, Control toggles (Skill button vs Swipes, Auto-sprint, Camera), Link Account buttons, Copy UID, Credits/Legal | default, linking account, UID copied |

## Flows

```
F01 First-time onboarding & starter team setup
    S01 -> S02 (pick NFL team) -> S12 (starter pack) -> S22 (intro drill) -> S24 -> S03
    happy path clicks: 7
    edge: offline on launch, interrupted tutorial resumes on S02, choosing Guest vs linked account

F02 Play a Live Event & claim reward
    S03 -> S05 -> S06 -> S21 -> S22 -> S24 -> S12 (if pack reward) -> S05
    happy path clicks: 5 (excluding on-field play inputs)
    edge: insufficient stamina (opens refill prompt), event timer expires before kickoff, drill failed (partial XP/no win pack)

F03 Open Pro Pack & equip roster upgrade
    S03 -> S11 -> S12 (flip cards -> Update Team) -> S07
    happy path clicks: 5
    edge: insufficient Coins/Cash, duplicate card already in lineup, network drop mid-pack (cards placed in Inbox S04 / Binder S09)

F04 Complete a Set (e.g., Trophy Upgrade or Domination)
    S03 -> S10 (select category & set) -> S10 (Auto Add / manual slot) -> S10 (Claim) -> S12 -> S09
    happy path clicks: 6
    edge: missing required collectible/trophy tier, player currently locked in active Lineup S07 (must unslot first), repeatable cooldown

F05 Browse & buy a card on the Auction House
    S03 -> S13 (Search filter -> Apply -> Refresh) -> S14 (Bid or Buy It Now -> Confirm) -> S04 / S09
    happy path clicks: 7
    edge: card already bought ("Auction Expired"), outbid mid-countdown, insufficient Coins, snipe race collision

F06 Post an item to the Auction House & collect Coins
    S03 -> S09 (or S07) -> S15 (set Start, BIN, Duration -> Post) -> [wait] -> S14 (Claim Coins minus 10% tax)
    happy path clicks: 6
    edge: non-auctionable master/starter item blocked, Start Bid > BIN validation error, item expires unsold (return to S09)

F07 Play an asynchronous H2H drive & set Gameplan Counters
    S03 -> S17 (slot defensive counters) -> S16 (pick opponent pin or active match) -> S21 -> S22 -> S24 -> S16
    happy path clicks: 7 (plus drive plays)
    edge: countered play triggers instant sack/loss, opponent forfeits/times out after 48h, promotion/demotion animation at division thresholds

F08 Advance through a 16-game Season to Super Bowl
    S03 -> S18 -> S21 -> S22 (4 quarters) -> S23 (optional Save & Exit) -> S24 -> S18
    happy path clicks: 4 (to kickoff)
    edge: game saved mid-quarter resumes at exact clock/down/distance, missed playoffs restarts season, Super Bowl win grants Master collectible

F09 Compete in League vs. League (LvL) tournament
    S03 -> S19 -> S20 (select rival target) -> S21 -> S22 (play 3 drives) -> S24 -> S20
    happy path clicks: 6
    edge: kicked from league mid-tourney, rival already targeted by league mate, league achievement threshold unlocked mid-drive

F10 Refill Stamina via Madden Cash or Level Up
    S06 (insufficient stamina modal) -> S11 / Refill Confirm -> S06 (or S24 Level-Up automatic refill + cap increase)
    happy path clicks: 2
    edge: insufficient Madden Cash redirects to S11 IAP tab, level cap (50) stops automatic level-up refills
```

## Components

| component | variants | states | used on |
| --- | --- | --- | --- |
| Top Resource HUD | Full Hub, Compact Modal | default, low stamina, regenerating countdown | S03, S05, S07, S09, S10, S11, S13, S16, S18, S19 |
| Slide-out Sidebar Nav | Collapsed, Expanded | open, closed, active route highlighted, badge count | S03 (and accessible from hub screens) |
| Player Card | Mini Tile, Lineup Slot, Auction Strip, Full Flippable | Bronze, Silver, Gold, Elite, Promo/Master; front, back, boosted OVR (green/blue) | S07, S08, S09, S10, S12, S13, S14, S15 |
| Tier & Boost Pill | Bronze, Silver, Gold, Elite, Special | static, glowing (elite pull), boost tooltip | S07, S08, S10, S12, S13 |
| Filter & Search Drawer | Binder Filter, AH Search Filter | collapsed, expanded, active filters applied | S09, S13 |
| Set Slot Card | Empty, Filled, Locked | unfilled, eligible highlight, filled, non-auctionable lock | S10 |
| Play Diagram Card | Run, Short Pass, Long Pass, PA, Special Teams | default, selected, countered warning (post-play) | S21 |
| Virtual Thumbstick | Floating, Fixed | idle, dragging, sprint threshold | S22 |
| Skill Move Pad / Gesture Zone | Button Mode, Swipe Mode | idle, truck, juke, spin, hurdle, stiff arm | S22 |
| Receiver Pass Icon | WR1, WR2, TE, RB, Slot | open, covered, tapped (standard), dragged (lead pass) | S22 |
| Kicking Meter | Field Goal / PAT, Kickoff | aiming, power rising, accuracy snap | S22 |
| Modal Dialog | Info/Alert, Confirm Purchase/Bid, Level-Up Celebration | open, loading, error, dismissed | S04, S06, S11, S14, S23, S24 |
| Toast / Banner | Outbid Alert, Set Ready, Achievement Unlocked | entering, visible, dismissed | S03, S13, S16, S19, S25 |

## Inferred data model

```
UserProfile      id, uid_display, display_name, avatar_team_id, level, xp,
                 stamina_current, stamina_max, stamina_updated_at,
                 coins, madden_cash, fans_total, h2h_division,
                 linked_providers (guest | facebook | gamecenter | ea_id),
                 control_prefs (json)
                 evidence: S01, S03, S16, S26, EA Help docs
                 confidence: high

TeamIdentity     id, city, name, abbr, conference (AFC|NFC), division,
                 primary_color, secondary_color, stadium_name, playbook_style
                 evidence: S02, S07, S18 (32 NFL teams)
                 confidence: high

PlayerTemplate   id, first_name, last_name, team_id, position, program_name,
                 tier (bronze|silver|gold|elite), base_ovr, is_auctionable,
                 boost_stat, boost_amount, boost_scope (team|position|self),
                 stats (json: spd, str, agi, acc, awr, cat, cit, rte, thp, tha,
                        tas, tam, tad, trk, elu, bcv, pbk, rbk, tak, htp,
                        pwm, fnm, bsh, mcv, zcv, prs, kpw, kac)
                 evidence: S07, S08, S12, Muthead / r/MaddenMobileForums archives
                 confidence: high

PlayerInstance   id, owner_id, template_id, acquired_at, status (roster|bench|auction|set_locked)
                 evidence: S07, S08, S09, S10, S15
                 confidence: high

LineupSlot       user_id, slot_key (QB, HB, FB_FLEX, WR1, WR2, TE, WR_TE_FLEX,
                 OT1, OT2, OG1, OG2, C, DE1, DE2, DT1, DT2, OLB1, OLB2,
                 MLB1, MLB_FLEX, CB1, CB2, NICKEL, DIME, FS, SS, K, P, KR, PR),
                 unit (offense|defense|special_teams), player_instance_id
                 evidence: S07 (30 slots: 12 Off, 14 Def, 4 ST)
                 confidence: high

CollectibleItem  id, owner_id, template_id, category (trophy|promo|domination|master|quicksell),
                 tier (bronze|silver|gold|elite|special), quicksell_coins,
                 is_auctionable, quantity
                 evidence: S09, S10, S13
                 confidence: high

SetDefinition    id, category, title, description, requirements (json: [{type, tier, qty}]),
                 reward_pack_id, is_repeatable, cooldown_seconds, expires_at
                 evidence: S10, MM16 Sets system
                 confidence: high

SetProgress      user_id, set_id, slotted_item_ids (json), completions_count, last_completed_at
                 evidence: S10
                 confidence: high

PackDefinition   id, title, cost_coins, cost_cash, item_slots (json: [{guaranteed_tier, count, odds}]),
                 limit_per_user, expires_at
                 evidence: S11, S12 (Pro Pack 7,500 coins / 150 cash)
                 confidence: high

LiveEvent        id, title, program_name, map_x, map_y, stamina_cost, challenge_type
                 (passing_drill|rushing_drill|oklahoma|comeback|full_quarter),
                 difficulty, first_win_reward_id, repeat_reward_id, starts_at, ends_at
                 evidence: S05, S06
                 confidence: high

AuctionListing   id, seller_id, item_type (player|collectible), item_instance_id,
                 start_price, current_bid, buy_now_price, highest_bidder_id,
                 duration_hours (4|8|12|24), created_at, expires_at,
                 status (active|sold|expired|claimed), tax_rate (0.10)
                 evidence: S13, S14, S15 (10% EA tax, BIN, timers)
                 confidence: high

H2HMatch         id, player_a_id, player_b_id, division_at_start, fan_stakes,
                 score_a, score_b, current_turn_user_id, drive_number (1..6),
                 status (active|completed|expired), updated_at
                 evidence: S16, S24 (asynchronous 3-drive per side turn-based H2H)
                 confidence: high

DriveRecord      id, match_id, offense_user_id, drive_index, plays (json: [{play_id, yards,
                 was_countered, result}]), points_scored
                 evidence: S16, S23
                 confidence: high

GameplanSlot     user_id, slot_index, play_id, play_category
                 evidence: S17 (MM16 specific play counter slotting)
                 confidence: medium

SeasonCampaign   id, user_id, season_number, user_team_id, current_week (1..20),
                 wins, losses, status (regular|playoffs|super_bowl|completed)
                 evidence: S18 (16-game NFL schedule + Playoffs + Super Bowl)
                 confidence: high

SeasonGame       id, campaign_id, week_number, opponent_team_id, is_home,
                 user_score, cpu_score, quarter, clock_seconds, ball_yardline,
                 down, yards_to_go, status (pending|in_progress|final)
                 evidence: S18, S23 (Save & Exit resumes mid-game)
                 confidence: high

League           id, name, badge_id, min_ovr, min_fans, is_open, total_fans,
                 commissioner_id, chat_channel_id
                 evidence: S19
                 confidence: high

LeagueMember     league_id, user_id, role (commissioner|admin|member), joined_at
                 evidence: S19
                 confidence: high

LeagueTournament id, league_a_id, league_b_id, status (searching|active|finished),
                 score_a, score_b, started_at, ends_at
                 evidence: S20 (LvL 3-drive tournament wars)
                 confidence: high

LeagueAchievement league_id, metric (passing_yards|rushing_yards|season_wins),
                  tier (1..10), progress_value, target_value, reward_template_id
                  evidence: S19 (Rice, Emmitt Smith, Devin Hester 99 OVR rewards)
                  confidence: high

PlayDefinition   id, unit (offense|defense|special_teams), formation, name,
                 category (run|short_pass|long_pass|pa|zone|man|blitz|st),
                 routes_and_assignments (json)
                 evidence: S21, S22
                 confidence: medium (exact play counts per MM15/MM16 playbook inferred)
```

Relationships:
- `UserProfile` 1-n `PlayerInstance`, 1-30 `LineupSlot`, 1-n `CollectibleItem`, 1-n `SetProgress`, 1-n `GameplanSlot`, 1-n `SeasonCampaign`
- `TeamIdentity` 1-n `PlayerTemplate`, 1-n `SeasonGame`
- `PlayerTemplate` 1-n `PlayerInstance`
- `UserProfile` n-n `H2HMatch` (via `player_a_id`, `player_b_id`), 1-n `DriveRecord`
- `AuctionListing` n-1 `UserProfile` (seller & highest bidder)
- `League` 1-n `LeagueMember`, 1-n `LeagueAchievement`, n-n `LeagueTournament`
- `SeasonCampaign` 1-n `SeasonGame`

## Feature matrix

See [features.csv](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/features.csv). Total rows: 42 (Buildable — Must: 25, Should: 9, Could: 4; Out-of-scope Skip: 4).

## Out of scope (cannot or should not be cloned)

- **EA's live player network & real-time opponent pool:** Cannot connect to EA's historical 2015–2016 servers or active player base; multiplayer H2H/LvL/Auction House must run against a private backend (or simulated AI market/opponents for single-player testing).
- **Real-money Apple App Store IAP billing:** Madden Cash purchases via StoreKit (`skip`) are replaced with free/earned progression or sandboxed currency grants for a personal build.
- **EA Sports proprietary assets & binaries:** Do not decompile `.ipa` binaries, scrape EA endpoints, or rip proprietary 3D models, animations, commentary audio, or card artwork; rebuild all UI, 3D models, and logic clean-room.
- **Personal-use NFL Teams & Players boundary:** Per project scope, this is strictly a personal, non-distributed build that models the 32 NFL franchises and NFL player roster database using clean-room/public sports data. If the project is ever shared or distributed publicly, `/replica-brand` must be run to strip all NFL/NFLPA trademarks and player likenesses.

## Size

Screens: 26, Flows: 10, Entities: 21.
Hard parts:
1. Real-time 3D football gameplay engine (22-player physics, route running, blocking/shedding, tackling, ball flight, camera, and touch/gesture passing & skill moves).
2. Asynchronous H2H & LvL state machine with mid-game/drive persistence, Gameplan play counters, and defensive AI simulation.
3. High-concurrency Auction House with atomic bidding/BIN locking, countdown timers, and 10% coin sink accounting.
4. Full 30-slot OVR + team-wide stat-boost calculator, Set validation, and 32-team NFL player/playbook data authoring.

Size: **XL** (Full Game Scope spans multiple quarters if built end-to-end; recommend vertical-slicing in `/replica-architect`: Phase 1 Ultimate Team Economy + Simulated/2D Drives, Phase 2 3D On-Field Engine, Phase 3 Async H2H/Leagues/AH).
