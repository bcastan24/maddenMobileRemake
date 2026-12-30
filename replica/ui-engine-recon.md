# Madden NFL Mobile 16 — UI, Card Rendering, Live-Ops & Economy Recon ("The HOW")

**Scope:** Clean-room technical recon of how *Madden NFL Mobile 16* (2015–16) structures and executes its user interface, card rendering pipeline, Sets, Limited-Time (LTM) programs, Live Events, Head-to-Head (H2H), Store, and Auction House—written as an actionable **"HOW" blueprint** for implementation.

**Sources:**
- Public MM16 UI walkthroughs & screen captures in `replica/screens/` (including `V07-menu-transition-pack-opening.mp4`)
- Public Madden Mobile 16 community guides (Muthead, EA Help, Reddit r/MaddenMobileForums)
- Direct gap audit of `godot/GridironClassic/scripts/ui/` (`MainShell.gd`, `LineupBinderView.gd`, `StoreSetsAuctionView.gd`, `ModesHubViews.gd`)

---

## 1. Shell Architecture, Navigation & iOS Safe-Area Handling

### 1.1 Persistent Top HUD & Slide-Out Drawer
Every non-gameplay screen sits inside a single persistent **Shell Chrome** (`52–58px` top bar + slide-out left drawer):
- **Top Bar (Left → Right):**
  1. `☰` Hamburger Menu button (toggles slide-out drawer with dark scrim)
  2. Active Screen Title (`LIVE EVENTS`, `MY TEAM`, `SETS`, `STORE`, `AUCTIONS`, etc.)
  3. Active Team Crest + Team OVR pill (`OVR` + `OFF / DEF / ST` breakdown on tap)
  4. **Stamina Meter:** Lightning bolt icon + `current / max` + live `MM:SS` regen countdown (`1 stamina / 5 min`)
  5. **Coins** counter (gold coin icon) + **Madden Cash** counter (green bill icon)
- **Slide-Out Drawer Routes (Exact MM16 Hierarchy):**
  - Primary Modes (team/mode-colored accent bars): `LIVE EVENTS`, `HEAD TO HEAD`, `SEASON`, `LEAGUES`
  - Team & Economy: `MY TEAM`, `MY ITEMS`, `SETS`, `AUCTIONS`, `STORE`
  - Meta & Utility: `GAMEPLAN`, `TROPHY ROOM`, `INBOX & NEWS`, `SETTINGS`

### 1.2 How iOS Safe Areas Prevent Cut-Off Borders
Hardcoding safe margins to a fixed `1280×720` reference clips buttons on modern iPhones with rounded corners, Dynamic Island/notch, and the bottom Home Indicator.
- **HOW to implement:**
  1. Query `DisplayServer.get_display_safe_area()` (in screen pixels) and convert to viewport coordinates via `get_viewport().get_visible_rect().size / Vector2(DisplayServer.window_get_size())`.
  2. Apply the resulting `left`, `right`, `top`, `bottom` insets to the **root shell container**, while letting full-bleed stadium/map backgrounds extend edge-to-edge behind it.
  3. Enforce minimum `44×44 pt` touch targets on all corner/edge buttons (`☰`, `BACK`, `FLIP`, `SNAP BALL`) and keep them inside the safe-area rectangle.

---

## 2. How Cards Are Rendered In-Game

MM16 cards feel iconic because they are **multi-layered composite widgets**, not plain rectangles with text.

### 2.1 Five-Layer Card Rendering Stack
Every player card (mini on lineup pitch, standard in binder/packs, large in inspect modal) renders the exact same 5-layer hierarchy scaled proportionally:
1. **Layer 1 — Tier / Program Foil Frame:**
   - Base tiers: **Bronze** (copper/brown), **Silver** (brushed steel), **Gold** (metallic gold), **Elite** (crimson/red metallic with subtle inner glow/shine).
   - Special frames: **Master** (obsidian + gold/crimson), **Legend** (vintage gold/parchment), **Game Changers** (neon green/carbon), **Flashback** (retro Polaroid/sepia-gold), **TOTW** (electric blue/steel), **Ultimate Freeze** (frosted ice/cyan), **Golden Ticket** (iridescent gold).
2. **Layer 2 — Team-Tinted Backdrop & Watermark:**
   - Diagonal gradient tinted with the player's NFL team `primaryHex` + faint program/team watermark behind the portrait.
3. **Layer 3 — Player Portrait / Action Cutout:**
   - Crisp `TextureRect` (`STRETCH_KEEP_ASPECT_COVERED`, bottom-anchored inside frame) with subtle drop shadow—**never** stretched or squashed, and never showing mismatched player photos (each card ID maps 1-to-1 to its verified portrait asset).
4. **Layer 4 — Top Badges:**
   - **Top-Left OVR + Position Shield:** Heavy condensed OVR (`96`) above position (`QB`, `HB`, `WR`, `MLB`). If boosted by lineup aura, OVR renders in **bright green** (`#4ADE80`) with a subtle up-arrow.
   - **Top-Right Crest:** NFL team logo (or Program badge for Legends/Collectibles).
5. **Layer 5 — Bottom Nameplate & Boost/Lock Strip:**
   - Dark steel nameplate bar with **First Name** (small, muted) + **LAST NAME** (bold white uppercase).
   - **Boost Pill** (when applicable, e.g. `+2 SPD`, `+2 AWR / -1 STR` for Game Changers).
   - **Unauctionable (`NAT`) Lock Icon** in bottom corner if item cannot be posted on the Auction House.

### 2.2 Card Front ↔ Card Back Flip ("Inspect Modal")
Tapping any card opens the **Player Card Detail Modal**:
- **Front View:** Full-size card + quick actions (`SWAP`, `PUT IN SET`, `POST ON AUCTION`, `QUICKSALE` for coins).
- **Flip Button (`↻`):** Animates a `scale.x: 1 → 0 → 1` (`0.18s`) card flip to reveal the **Card Back**:
  - **Core Attributes Grid:** All gameplay stats (`SPD`, `ACC`, `AGI`, `STR`, `AWR`, `CTH`, `CIT`, `RTE`, `JMP`, `CAR`, `TRK`, `ELU`, `BCV`, `SPM`, `JKM`, `SFA`, `PBK`, `RBK`, `THP`, `TAS`, `TAM`, `TAD`, `TAK`, `POW`, `BKS`, `PUR`, `PLR`, `MCV`, `ZCV`, `PRS`, `KPW`, `KAC`)—highlighting boosted stats in **green** (`+X`) and penalized stats in **red** (`-X`).
  - **Metadata:** Program name, NFL Team, Height/Weight, Boost aura description, and Acquisition source.

---

## 3. How Sets Work

Sets are MM16's core item-sink and progression engine, converting surplus players, trophies, and event collectibles into high-OVR rewards.

### 3.1 Set Categories & Organization
- **Tabs:** `PLAYERS`, `UPGRADES`, `TEAM SETS`, `LIVE EVENTS`, `WHEEL`, `LEAGUES`
- **Set Tile States:**
  - `In Progress`: Shows `X / Y` progress bar and fractional counter (`4 / 10`).
  - `Ready to Claim`: Highlighted border + pulsing `CLAIM` badge when all slots are filled.
  - `Completed`: Green checkmark + dimmed tile (for one-time sets like Team Sets or Master Sets).
  - `Cooldown / Repeatable`: Shows `REDEEMABLE` or remaining cooldown timer (for Trophy Upgrades, Wheel of Packs, Quicksell sets).

### 3.2 Slot Mechanics, Escrow & Auto-Add
1. **Two Slot Types:**
   - **Exact-ID Slot:** Accepts only a specific collectible/player (e.g., *Domination Offensive Agility*).
   - **Predicate / Wildcard Slot:** Accepts any unslotted item matching a rule (e.g., *Any 5 Gold Players*, *Any 10 Bronze Trophies*, *Any 3 Dallas Cowboys Silver Players*).
2. **Escrow Rule (Reversible Until Claimed):**
   - Slotting an item moves it from the active binder into the Set's **escrow array** (so it cannot be double-slotted or sold while in the set).
   - Tapping a filled slot **returns** the item to the binder—items are only **permanently consumed** when the user taps `CLAIM` / `COMPLETE SET`.
3. **`AUTO-ADD` / `ADD ALL` Button:**
   - Scans the user's binder for eligible items, **excludes starting lineup players**, sorts **lowest OVR first**, and fills matching empty slots in one tap.
4. **Reward Claim Flow:**
   - `CLAIM` validates `filled == required`, deletes escrowed items, marks set completed (or starts cooldown), and immediately launches the **Pack-Opening / Reward Reveal** overlay.

---

## 4. How Limited-Time (LTM) Cards & Sets Work

MM16 drives daily engagement through **time-boxed content** using two distinct LTM mechanisms:

1. **Pack-Only Limited-Time Pull Windows (`24h–72h`):**
   - Used for **TOTW Hero**, **Football Outsiders**, **Weekend Legend Bosses**, and **Golden Tickets**.
   - **HOW it works:** Each LTM card carries `availableFrom` and `availableUntil` timestamps. Pack loot tables filter eligible LTM IDs against `current_time`, and the Store displays a live countdown banner (`48 HR LIMITED EDITION!`).
2. **Timed Promo Programs & Mystery Gifts (`7–14 days`):**
   - Used for **Ultimate Freeze**, **Most Feared**, **Road to the Ring (RTTR)**, and **Campus Heroes**.
   - **HOW it works:** Timed Live Events drop promo collectibles/tokens → slotted into timed Promo Sets before `expiresAt`.
   - **Mystery Gifts / Locked Presents:** Rewarded as sealed box items with an `unlocksAt` timestamp. Before `unlocksAt`, tapping shows `OPENS ON DEC 25`; once `now >= unlocksAt`, tapping opens it like a pack!
3. **Year-Long Collectible Grinds (`Domination` & `Gauntlet`):**
   - Require `10 Offense + 10 Defense` unique collectibles. Because drops are random, MM16 pairs them with a **2-for-1 Collectible Exchange Set** (`Any 2 Domination Collectibles → 1 Random Domination Collectible`) so players aren't permanently soft-locked by duplicates.

---

## 5. How Live Events & Head-to-Head (H2H) Work

### 5.1 Live Events (USA Map + Stamina + Drills)
- **USA Map UI:** Pan/zoomable map of the US with color-coded **Event Pins** pinned to NFL stadium cities:
  - **Blue:** Daily Coin / XP / Scrimmage drills
  - **Gold:** Legends / TOTW / Game Changers / Flashbacks
  - **Red:** Domination / Gauntlet (hardest CPU)
  - **Promo Color (e.g., Ice Blue):** Ultimate Freeze / Seasonal
- **Pin Detail Drawer:** Shows Event Name, Drill Type, **Stamina Cost (`2–10 ⚡`)**, **First-Win Bonus** (`1st WIN: +500 Coins, +100 XP, Promo Pack`), Repeat Reward, and Expiration Timer.
- **Stamina & XP Level-Up Loop:**
  - Stamina regenerates at `1 ⚡ per 5:00` (offline-safe via `lastStaminaTimestamp` delta calculation on app resume).
  - Completing events awards `XP`; **leveling up immediately refills Stamina to 100%** and increases `maxStamina` (`+1` per level up to cap).
- **Drill Variety:** `Oklahoma Drill` (trench 1v1/2v2), `Passing/Rushing Zones` (hit target zones), `Obstacle Course` (weave through cones/dummies), `Comeback` (4th Qtr deficit), and `Domination` (full 4th Qtr All-Madden comeback).

### 5.2 Head-to-Head (H2H) Asynchronous Drive Loop
- **Division Ladder & Fans:** `Rookie` → `Pro` → `All-Pro` → `All-Madden` → `Hall of Fame`.
  - Winning a 3-drive match awards **Fans** (scaled by division); losing or getting stopped deducts Fans. Reaching **Hall of Fame** unlocks a Master Collectible.
- **3-Drive Turn-Based Match:**
  - User spends Stamina to start/play **Drive 1** (kickoff/25-yard line, score TD + 2pt/PAT, kick FG, or turn over on downs/INT/fumble).
  - Opponent's AI defense uses their **actual Lineup + Gameplan Counters**. After Drive 1, the CPU/opponent simulates their corresponding drive, alternating up to 3 drives each.
- **Gameplan & Counters UI:**
  - Dedicated `GAMEPLAN` screen with 5–10 counter slots (Bronze/Silver/Gold/Elite Counter items or specific Play Counters).
  - **Play History Log:** Shows the last 10 plays opponents called against you so you can slot counters against spammed plays (e.g., `HB Blast`, `TE Corner`).
  - When a play is countered in-game, a red **`COUNTERED!`** banner flashes and the defense gets an immediate `PLR`/`BKS`/`SPD` surge.

---

## 6. How Store & Auctions Work

### 6.1 Store & Pack-Opening Experience
- **Tabs:** `FEATURED`, `PLAYER PACKS`, `BUNDLES`, `MADDEN CASH`, `SEND A GIFT`
- **Pack Tile:** Foil pack artwork, `"i"` info button (exact odds/guaranteed contents), purchase counter (`0 / 3`), and `Coins` / `Cash` buy button with confirmation dialog.
- **Pack-Opening Sequence (4 Steps, matching `V07-menu-transition-pack-opening.mp4`):**
  1. **Preview:** Pack centered on dark stadium-tunnel backdrop; `OPEN PACK` or `OPEN LATER` (saves to Unopened Packs).
  2. **Rip:** Tap/swipe pack → foil tears open with `pack_rip` SFX and particle burst.
  3. **Card Fan:** 5–7 NFL Shield card backs fan out horizontally; `REVEAL ALL` button bottom-right.
  4. **Flip & Action:** Tap individual backs (Elite cards trigger crimson/gold flash + `elite_pull` chime!) or `REVEAL ALL` → bottom bar offers **`GO TO SETS`**, **`UPDATE TEAM`** (auto-slots any OVR upgrades immediately!), and **`CONTINUE`**.

### 6.2 Auction House (`BROWSE`, `MY BIDS`, `MY AUCTIONS`, `SELL`)
- **Search & Filter Drawer:** Filter by `Player Name`, `Position`, `Tier` (`Bronze/Silver/Gold/Elite`), `OVR Min–Max`, `NFL Team`, `Program`, `Bid Price`, and `Buy Now Price`.
- **5-Minute Batch Refresh:** Market listings populate/refresh on `5:00` intervals with a visible `REFRESH` button and countdown, creating an authentic "sniping" loop for underpriced `BUY NOW` cards.
- **Bidding vs. Buy Now:**
  - `BID`: Deducts coins into bid escrow; if outbid, coins are **immediately refunded** and the row in `MY BIDS` flips to red `OUTBID`.
  - `BUY NOW`: Instant purchase, moves card straight to `MY ITEMS` / Unopened Claim.
- **Selling & 10% Tax:**
  - `SELL` tab lists all auctionable binder items (locked `NAT` items hidden/badged). User sets `Start Bid`, `Buy Now`, and `Duration` (`4h / 8h / 12h / 24h`).
  - On sale completion, **`10%` Auction House tax** is deducted (`payout = floor(sale_price * 0.90)`) when the user taps `CLAIM COINS` in `MY AUCTIONS`.

---

## 7. Direct UI Gap Audit: Current Codebase vs. MM16 Target

| UI Area | Current State (`scripts/ui/`) | Gap vs. MM16 Target | Fix Needed |
| :--- | :--- | :--- | :--- |
| **Safe Area / Screen Edges** | Hardcoded `Vector2(1280, 720)` safe margins in `LineupBinderView.gd` & `MainShell.gd` | Clips/blocks edge buttons on iPhone notch & rounded corners | Compute insets dynamically from `DisplayServer.get_display_safe_area()` (§1.2) |
| **Card Rendering & Pictures** | Portrait mismatches / duplicates reported; no card-back flip | Missing 1-to-1 portrait mapping, `NAT`/Boost pills, and flip-to-back stats | Enforce 1-to-1 card-to-portrait audit + 5-layer stack + `0.18s` flip-to-back (§2) |
| **Sets** | Basic list/claim in `StoreSetsAuctionView.gd` | Missing `AUTO-ADD` (lowest OVR, excluding starters), reversible escrow, and repeatable cooldowns | Add escrow array, `AUTO-ADD`, and `TEAM SETS` / `WHEEL` / `UPGRADES` tabs (§3) |
| **LTM Cards & Sets** | Static catalog | No `availableFrom/Until` windows, countdown badges, or `Mystery Gift` unlock dates | Add timestamp window checks + Store/Set countdown badges (§4) |
| **H2H & Gameplan** | Basic H2H match launch & static counter IDs | No `Play History` log or interactive `Gameplan` counter slotting UI | Add `GAMEPLAN` slot screen + opponent play-history tracker (§5.2) |
| **Auction House** | Local mock list | Missing 5-minute batch refresh cycle, `10%` tax breakdown on claim, and `OUTBID` refund flow | Add `5:00` batch timer, `OUTBID` escrow refund, and `10%` tax display (§6.2) |
