# Madden NFL Mobile 16 — Gameplay Engine, 3D Player & AI Recon ("The HOW")

**Scope:** Clean-room technical recon of how *Madden NFL Mobile 16* (2015–16) implements its 3D gameplay engine, player models/animations, stat-driven game logic, and CPU offense/defense AI so gameplay feels **consistent, skill-responsive, readable, and fun** on mobile touchscreens.

**Sources:**
- Public MM16 gameplay & UI reference clips captured in `replica/screens/V01-*.mp4` through `V07-*.mp4` and screenshots in `replica/screens/`
- Public Madden Mobile / Madden NFL attribute & gameplay documentation (EA Help, Muthead, community gameplay testing)
- Direct gap audit of current prototype in `godot/GridironClassic/scripts/gameplay/FootballField3D.gd` and `assets/models/player_rigged.glb`

---

## 1. How the MM16 Core Gameplay Loop & Touch Controls Work

MM16 feels responsive because **input, physics, camera, and animation are tightly coupled** around a fixed-timestep simulation (`60 Hz`) with clear visual feedback at every phase.

### 1.1 Play State Machine & Transitions
| Phase | Duration / Trigger | What Happens in Engine |
| :--- | :--- | :--- |
| `playcall` | Until user picks play (25s play clock) | Formation & personnel loaded; defense matches personnel (Base/Nickel/Dime/Goal Line). |
| `huddleBreak` | `0.8s` | Players jog/align from huddle to formation coordinates while camera glides into pre-snap boom. |
| `preSnap` | Until `SNAP BALL` tap | QB under center or shotgun; `SNAP BALL` pulses; user can flip play or inspect route ribbons; defense shifts/shows coverage. |
| `snapExchange` | `0.25s–0.45s` | Center snaps ball to QB; on run plays, QB turns and **physically hands off or pitches** to RB (`liveHandoff`) while OL/DL fire off into first-contact frames. |
| `pocketAndRoutes` | Until throw, scramble past LOS, or sack | Pass icons (`Y`, `X`, `A`, `LB` / `B`) float above eligible receivers; OL/DL run per-tick block-shed checks; WRs run route waypoints; QB can move/scramble in pocket. |
| `ballInAir` | `0.35s–1.60s` (distance / `THP`) | Ball follows true 3D parabolic/bullet trajectory; defenders with `AWR`/`ZCV` break on throw release; target ring appears on turf at landing spot. |
| `liveRunner` | Until tackle, OOB, or TD | Ball carrier steered by virtual joystick; `SKILL MOVE` button + swipe gestures active; defenders compute `PUR` pursuit angles. |
| `tackleOrCatchResolve` | `0.45s–0.90s` | Paired collision/catch animation plays out (`Truck`, `Stiff Arm`, `Wrap Tackle`, `Big Hit`, `Dive`, `Catch-in-Stride`, `PBU`, `INT`). |
| `playOver` | `1.2s–2.0s` | Down/distance banner (`3RD & 5`, `FIRST DOWN`, `TOUCHDOWN`, `TURNOVER`), whistle/crowd SFX, play film logged, advance to next play or drive summary. |

### 1.2 How Touch Controls Feel Crisp (Not Floaty)
1. **Virtual Joystick (Bottom-Left):**
   - **Floating/Anchored Hybrid:** Deadzone radius `10%`, full-sprint ring at `75%` deflection.
   - **Velocity Curve:** Stick vector sets *desired* heading; actual velocity turns toward desired heading at a rate governed by `AGI` and accelerates at a rate governed by `ACC`. Players never snap-rotate 180° in one frame—sharp cuts plant the outside foot, scrub `12–20%` speed (less at high `AGI`), and burst back up.
2. **Passing Touch Gestures (Tap vs. Hold vs. Lead):**
   - **Quick Tap (`< 0.18s`):** **Lob / Touch Pass** — higher arc (`z_apex`), slower air speed, drops over underneath LBs.
   - **Hold (`>= 0.18s`):** **Bullet Pass** — flat trajectory, high velocity scaled by `THP`, fits tight windows before DBs break.
   - **Swipe/Drag on Throw:** **Pass Lead** — offsets target point ahead/inside/outside of receiver's velocity vector (`±1.5–2.5 yds`).
   - **Tap Receiver Icon Fade:** Icons gray out if receiver is behind LOS on a screen-blocked path or once QB crosses LOS (converting HUD to `SLIDE` / `SKILL MOVE`).
3. **Dynamic Boom Camera ("Broadcast-Action"):**
   - **Pre-snap:** Closer, angled slightly downfield (`~38°` pitch) so you can read the box and coverage shell.
   - **Post-snap (Pass):** Smoothly pulls back (`lerp` over `0.6s`) so all 3–4 WR routes and deep safeties remain visible inside the 16:9 frame.
   - **Ball in Air / Open-Field Run:** Tracks midpoint between ball/carrier and nearest downfield threat, clamping laterally so sidelines never clip off-screen.

---

## 2. How Accurate 3D Football Players Are Modeled & Animated

Generic capsule-like characters with painted-on stripes look "toy-like" because real football players have an unmistakable **padded silhouette, position-specific build, and grounded athletic motion**.

### 2.1 Silhouette & Gear Anatomy (What Makes a 3D Football Player Look Real)
Instead of a single uniform humanoid mesh, an authentic mobile 3D football player uses a modular or cleanly sculpted multi-material mesh with these proportions:
1. **Helmet & Head (`Head` bone):**
   - Rounded polycarbonate shell (slightly egg-shaped front-to-back, `metallic: 0.35`, `roughness: 0.18` clearcoat) with **ear holes** and **center stripe** material slot.
   - **3D Facemask Cage:** Separate metallic bar cage (`#CBD5E1` or team-colored) with brow bar, vertical nose guard, and jaw bars—never a flat texture.
   - **Chinstrap + Visor (optional for skill stars):** White/black Y-strap connecting helmet to jaw; tinted/clear visor for signature players.
   - **Team Decals:** Left & right `Sprite3D` or UV decal panels conforming to helmet sides.
2. **Shoulder Pads & Torso (`Chest` / `Spine` bones):**
   - **Padded V-Taper:** Wide, sloped deltoid/epaulet caps (`~1.35x` natural shoulder width), raised backplate/collar pad around the neck, and tight jersey tuck at the waist.
   - **Jersey Numbers & Nameplate:** Crisp front, back, and shoulder-TV numbers (`Label3D` or dynamic `ViewportTexture` baked onto chest/back quads) + upper-back nameplate.
3. **Arms, Hands & Accessories:**
   - Sculpted biceps/forearms with optional **shooter sleeves / turf tape / wristbands** (white/team color) and **receiver/lineman gloves** (distinct material slot).
   - Dedicated `BallSocket` (`Marker3D`) parented to `HandR` (and `HandL` for two-hand tuck) so the football locks into the palm during dropback, handoff, and sprint.
4. **Lower Body & Cleats:**
   - **Thigh & Knee Pads:** Subtle bulges under football pants (`roughness: 0.78`), belt at waist, and **team-striped socks + sculpted cleats** at the ankles.

### 2.2 Position-Based Body Scaling (Instant Visual Readability)
Apply non-uniform bone/mesh scale presets at spawn based on `position` + `weight`:
| Archetype | Positions | Height Scale | Torso/Shoulder Width | Waist/Thigh Bulk | Visual Effect |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Skill / Speed** | WR, CB, FS, SS | `1.00–1.04` | `0.94` | `0.90` | Lean, long-striding athletes |
| **Backfield** | HB, QB | `0.96–1.01` | `1.02` | `1.04` | Compact, muscular lower center of gravity |
| **Hybrid / Heavy** | TE, LB, FB | `1.03–1.07` | `1.12` | `1.10` | Broad-shouldered, imposing |
| **Trenches** | OT, OG, C, DT, DE | `1.04–1.08` | `1.24` | `1.26` | Wide, heavy base in the box |

### 2.3 Skeletal Rig & Velocity-Matched Animation State Machine
Why animations look "janky": playing a fixed-speed run loop while sliding across turf at a different speed, or snapping between `Idle` and `Catch` with zero blend time.
- **Required Bone Hierarchy:** `Root` → `Pelvis` → `Spine` → `Chest` → `Neck` → `Head`; `Chest` → `ClavicleL/R` → `UpperArmL/R` → `ForearmL/R` → `HandL/R`; `Pelvis` → `ThighL/R` → `ShinL/R` → `FootL/R` → `ToeL/R`.
- **Core Animation Clips (with `0.10s–0.15s` crossfade):**
  1. `Stance_3Pt` (OL/DL) / `Stance_2Pt` (WR/DB/LB) / `Stance_QB` (under center vs shotgun)
  2. `Locomotion_BlendSpace1D`: `Idle` (`0 m/s`) → `Jog` (`3.5 m/s`) → `Sprint` (`8.5+ m/s`), with `anim_speed_scale = actual_speed / clip_ref_speed` so cleats never moonwalk.
  3. `QB_Dropback` (backpedal 3/5/7 step) → `QB_Throw_Short` / `QB_Throw_Deep` (ball released at exact arm-forward frame `t = 0.22s`, not frame 0).
  4. `Handoff_Give` (QB extends ball) + `Handoff_Take` (RB pockets ball in `BallSocket` as meshes cross within `0.8m`).
  5. `Block_Engage` / `Block_PassSet` / `Rush_Swim` / `Rush_Bull` (looping trench battle).
  6. `Catch_Stride` (over-shoulder/chest) / `Catch_Jump` (high-point) / `Catch_Dive` / `Breakup_Swat`.
  7. `Move_Truck` (lower shoulder) / `Move_Spin` (`360°` root/spine turn) / `Move_Juke_L/R` (hard lateral plant) / `Move_StiffArm`.
  8. `Tackle_Wrap` / `Tackle_BigHit` / `Tackle_Dive` / `TD_Celebrate`.

---

## 3. How Stat-Driven Game Logic Works (Consistent & Fair Formulas)

In a good football engine, **ratings are not cosmetic**—every throw, catch, block, skill move, and tackle uses a clear, repeatable formula comparing attacker vs. defender ratings, momentum, and distance.

> **Normalization helper:** Convert any `0–99` rating into a `0.0–1.0` skill factor centered around average (`75`):
> `norm(stat) = clamp((stat - 50.0) / 49.0, 0.0, 1.0)`

### 3.1 Movement, Cuts & Route Separation
- **Max Speed (`m/s`):** `v_max = 6.2 + norm(SPD) * 3.1` (`~6.2 m/s` for 50 SPD OL up to `9.3 m/s` for 99 SPD WR/CB; multiply by `0.94` when carrying ball).
- **Acceleration (`m/s²`):** `accel = 9.0 + norm(ACC) * 9.5` (controls burst off the line and out of route breaks).
- **Turn Rate & Cut Speed Retention (`AGI`):**
  - Turn speed: `omega = 5.5 + norm(AGI) * 7.0` rad/s.
  - Speed kept on a sharp `>60°` cut: `keep = 0.55 + norm(AGI) * 0.35`.
- **Route Crispness (`RTE` vs `MCV`):**
  - When a WR hits a route break waypoint, `cut_sharpness = norm(RTE)`.
  - High `RTE` executes the cut in `0.12s` with minimal deceleration; the covering CB must pass a `MCV + PLR` reaction check (`delay = 0.32s - norm(MCV) * 0.22s`) before mirroring the new vector—this organically creates realistic 1–3 yards of separation for elite route runners!

### 3.2 Passing Accuracy & Trajectory (`THP`, `TAS`, `TAM`, `TAD`, `TOR`)
- **Throw Velocity:** `v_ball = 19.0 + norm(THP) * 11.0` m/s (bullet) or `13.5 + norm(THP) * 6.5` m/s (lob).
- **Target Scatter Radius (yards):**
  - Pick accuracy stat by throw distance `d`: `d < 15 yds → TAS`, `15–32 yds → TAM`, `> 32 yds → TAD`.
  - If QB is moving at throw release, blend with `TOR` (`eff_acc = acc * 0.65 + TOR * 0.35`).
  - If defender is within `2.2m` (pressure), apply `-12` penalty to `eff_acc`.
  - Scatter radius: `r_scatter = (1.0 - norm(eff_acc)) * (0.4 + d * 0.06)` yards (sampled inside circle; `95+` accuracy drops dimes, `70` accuracy misses wide under pressure).

### 3.3 Catch Resolution Decision Tree (`CTH`, `CIT`, `SPC`, `JMP` vs `MCV`/`ZCV`, `POW`, `TAK`)
Instead of a flat coin-flip, resolve catch arrival in **4 deterministic stages**:

1. **Reach Check:**
   - Receiver reach radius = `1.15m + (height_m - 1.80) * 0.5 + norm(JMP) * 0.35`.
   - If `dist(wr, ball_land) > reach`: **Incomplete (Out of Reach)**.
2. **Contest Context Check:** Measure `d_def` = distance to nearest defender and `v_rel` = defender closing speed.
   - **Uncontested (`d_def > 2.2m`):**
     - `P(catch) = clamp(0.76 + norm(CTH) * 0.23, 0.72, 0.99)`.
   - **Contested / Traffic (`d_def <= 2.2m`):**
     - Compute **Offense Score:** `S_off = 0.55 * norm(CIT) + 0.25 * norm(CTH) + 0.20 * norm(SPC)` (add `+0.12 * norm(JMP)` if lob/high-point ball).
     - Compute **Defense Score:** `S_def = 0.45 * norm(def_cov) + 0.30 * norm(def_POW) + 0.25 * norm(def_CTH)` where `def_cov` is `MCV` or `ZCV` based on assignment, scaled by proximity `prox = clamp(1.0 - d_def / 2.2, 0.15, 1.0)`.
     - Net margin `M = S_off - S_def * prox`.
3. **Outcome Roll (from Margin `M`):**
   - `M >= +0.15`: **Clean Catch** (`85–95%` catch, `5–15%` jar-loose drop).
   - `-0.10 <= M < +0.15`: **50/50 Battle** → `55%` Catch (with hit-stun), `35%` Pass Breakup (PBU), `10%` INT (only if defender is between QB and WR or ahead of ball).
   - `M < -0.10`: **Defense Wins** → `60%` PBU/Knockdown, `25%` Drop, `15%–35%` Interception (scaled by defender `CTH` and whether defender is facing the ball).
4. **Post-Catch Momentum:**
   - Clean catch preserves `85%` of WR's sprint velocity (`RAC`); contested catch slows WR to `45%` for `0.3s` while securing the ball.

### 3.4 Blocking & Pass Rush (Per-Tick Engagement, Not a Global Timer)
Replace any single `pocket_lock` timer with **per-matchup trench duels** evaluated every `0.25s` after engagement:
- **Engagement:** When DL/LB comes within `1.1m` of assigned OL (or `0.9m` of RB/FB in pass pro), they lock into `Block_Engage`.
- **Pass Rush Duel (`PBK` + `STR` vs `PMV`/`FMV` + `BKS` + `STR`):**
  - `ol_power = 0.60 * norm(PBK) + 0.40 * norm(STR)` (add `+0.25` if double-teamed).
  - `dl_power = 0.50 * max(norm(PMV), norm(FMV)) + 0.30 * norm(BKS) + 0.20 * norm(STR)`.
  - Each `0.25s` tick: `shed_chance = clamp(0.10 + (dl_power - ol_power) * 0.35, 0.03, 0.45)`.
  - While engaged, OL gives ground slowly (`0.35 m/s` pushback if `dl_power > ol_power`). Once shed, DL switches to `QB_Pursuit` with a `0.2s` burst!
- **Run Blocking (`RBK` + `IBL` vs `BKS` + `STR`):**
  - On run plays, OL drives DL laterally/backward along the play's blocking angle (`RBK` vs `BKS`), opening visible **A/B/C gaps** that the RB (or CPU `BCV`) can read and hit.

### 3.5 Skill Moves & Tackling (`TRK`, `JKM`, `SPM`, `SFA`, `ELU`, `CAR` vs `TAK`, `POW`, `PUR`)
Every skill move has an **ideal distance window**, a **stat duel**, and a **clear HUD feedback callout** (just like MM16's `TRUCK SUCCESS | 92 AGILITY` popup):

| Skill Move | Trigger Window | Offense Duel Stat | Defense Counter Stat | On Success | On Fail / Mistimed |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Truck** | Head-on (`<= 1.6m`) | `0.6*TRK + 0.4*STR` + speed | `0.6*TAK + 0.4*POW` | Defender knocked down (`1.3s` stun), runner falls forward `+1.5 yds` | Runner stopped / big-hit fumble check (`CAR` vs `POW`) |
| **Juke** | Angle (`2.2m–4.0m`) | `0.6*JKM + 0.4*AGI` | `0.6*PUR + 0.4*AWR` | Lateral burst `1.8m`, defender frozen (`0.8s` stun) | Speed drops `25%`, defender closes |
| **Spin** | Tight/Pursuit (`1.5m–3.0m`) | `0.6*SPM + 0.4*ELU` | `0.5*TAK + 0.5*PLR` | `360°` slip past tackler, keeps `80%` speed | Lengthy spin exposes to clean tackle |
| **Stiff Arm** | Side angle (`<= 1.8m`) | `0.6*SFA + 0.4*STR` | `0.6*TAK + 0.4*BKS` | Shoves DB away (`1.0s` stun), keeps sideline lane | Arm-locked, dragged down (`-30%` speed) |

- **Passive Broken Tackles (`ELU` vs `TAK`):** On glancing contact (`angle > 55°` or defender diving from behind), check `norm(ELU) - norm(TAK)` for automatic shoestring/arm-tackle breaks.
- **Fumble Check (`CAR` vs `POW`):** Only rolled on `Big Hit` tackles (`POW >= 80` or failed Truck): `P(fumble) = clamp(0.02 + (norm(POW) - norm(CAR)) * 0.14, 0.005, 0.18)`.

---

## 4. How the CPU / AI Plays Against You Naturally & Fun

A fun CPU opponent is **predictable enough to read, smart enough to punish spam, and honest enough not to "cheat" with instant psychic reactions**.

### 4.1 CPU Defense Architecture
1. **True Coverage Assignments (No Generic Swarming):**
   - **Man Coverage (`Cover 0 / Cover 1 / Cover 2 Man`):** Each CB/S/LB is paired 1-on-1 to an eligible receiver (`WR1→CB1`, `WR2→CB2`, `TE→SS/LB`, `RB→MLB`). Defender targets an offset `0.8m` inside/behind the receiver's current position + `velocity * (0.28 - norm(MCV) * 0.18)` lead.
   - **Zone Coverage (`Cover 2 / Cover 3 / Cover 4`):** Each defender drops to a **field landmark** relative to LOS (e.g., `Flat: ±12m, +4m`, `Hook/Curl: ±5m, +9m`, `Deep Half: ±10m, +20m`, `Deep Third: 0/±13m, +22m`).
     - While in zone, defender patrols threats inside their zone radius (`7m`), then **breaks on the ball** only after `ballInAir` starts + a `ZCV` reaction delay (`0.30s - norm(ZCV) * 0.22s`).
   - **Blitz Packages:** 1–2 LBs or nickel CB shoot assigned A/B/C/edge gaps at the snap (`BLITZ` pass-rush target = QB).
2. **Play Recognition (`PLR`) — Making Play-Action & Misdirection Work:**
   - At snap on run or play-action plays, LBs and Safeties run a `PLR` check:
     - `diag_time = 0.65s - norm(PLR) * 0.45s`.
     - During `diag_time` on a **Play-Action** pass, low-`PLR` LBs step *forward* toward the fake handoff for `0.4s`, opening the intermediate seam/slant behind them—just like real football!
3. **Pursuit Angles (`PUR`) — Stopping Perimeter Cheese Without Teleporting:**
   - Defenders don't run at the runner's *current* `(x, y)` (which makes them trail endlessly behind sweeps). Instead, they compute an **intercept point**:
     `lead_t = clamp(dist / (def_spd + 2.0), 0.0, 1.4) * (0.45 + norm(PUR) * 0.55)`
     `target = runner_pos + runner_vel * lead_t`
   - High-`PUR` defenders cut off outside runs cleanly; low-`PUR` defenders take flatter angles and get outrun to the edge.
4. **Adaptive Playcalling & Difficulty Tiers:**
   - **Play History Memory:** Track user's last 6 offensive calls. On `Pro` / `All-Pro`, if the same play is called `>= 2` times in 4 snaps, CPU biases toward a counter shell (e.g., `Cover 2 Sink` vs corner spam, `Cover 4` vs 4 Verticals, `Pinch/Stack Box` vs HB Dive spam).
   - **Difficulty Scaling (Fair, Not Psychic):**
     - `Rookie`: `0.85x` CPU reaction speed, slower pass rush, rare user-drop penalties.
     - `Pro` (Default Fun): `1.00x` ratings, honest `PLR` delays, balanced coverage.
     - `All-Pro / All-Madden`: `1.08x` `PLR`/`ZCV` reaction speed, sharper `PUR`, higher blitz mix.

### 4.2 CPU Offense Architecture (When User Plays Defense)
1. **Realistic QB Read Progression (`AWR` + `TAS/TAM/TAD`):**
   - CPU QB does **not** throw instantly at `0.5s` every play. Each pass play tags routes `Read 1`, `Read 2`, `Read 3 (Checkdown)`.
   - QB steps through reads on a timer (`read_step = 0.75s - norm(AWR) * 0.25s` per read):
     - Check if current read has `nearest_def_dist >= openness_threshold` (`2.2m` for `All-Pro`, `2.8m` for `Pro`).
     - If open → wind up & throw (with normal `TAS/TAM/TAD` scatter!).
     - If all 3 reads are covered after `2.6s` → scramble if lane is open (`SPD >= 78`) or throw away / take sack! This makes **user pass-rushing and user coverage genuinely rewarding**.
2. **Ball Carrier Vision (`BCV`) for CPU RBs:**
   - On CPU run plays, instead of running straight into the OL's back, the CPU RB samples 3 candidate lanes (`Left Gap`, `Center Gap`, `Right Gap`) `2.5m` ahead, scores each by `dist_to_nearest_defender - block_density`, and steers toward the highest-scoring open lane (weighted by `BCV`), triggering a `Skill Move` if a user defender closes to `< 2.0m`.
3. **Situational Football AI (Clock, 4th Down, FG/Punt):**
   - **4th Down:** If `ball_yardline >= (100 - (32 + norm(KPW) * 22))` (in FG range) → kick FG; if trailing in 4th Qtr `< 60s` or `4th & <= 2` past midfield → go for it; otherwise → Punt.
   - **2-Minute Drill:** Under `45s` remaining while trailing, CPU calls quick-out/sideline/seam plays and hurries to the line.

---

## 5. Direct Gap Audit: Current Codebase vs. MM16 Target

Comparing `godot/GridironClassic/scripts/gameplay/FootballField3D.gd` & `player_rigged.glb` against this recon reveals the exact root causes of current gameplay issues:

| Area | Current Implementation (`FootballField3D.gd`) | Why It Feels Off | MM16 Target Fix |
| :--- | :--- | :--- | :--- |
| **Pass Catching** | `_resolve_pass_arrival()` uses 3 hardcoded floats (`0.92`, `0.72`, `0.42`) | Receiver `CTH`, `CIT`, `SPC`, `JMP` and DB `MCV`, `ZCV`, `POW` have zero effect | Implement 4-stage `CTH`/`CIT`/`SPC`/`JMP` vs `MCV`/`ZCV`/`POW` decision tree (§3.3) |
| **Pass Rush / Blocking** | `_step_defender()` uses a single `pocket_lock` float timer for all 4 DL | Pocket collapses identically every play; `PBK`, `RBK`, `BKS`, `STR` unused | Per-matchup `0.25s` block-shed duels + visible A/B/C run lanes (§3.4) |
| **Defense AI** | All non-DL defenders chase `(tx, ty)` with no coverage shells | No real Man/Zone/Blitz structure; no `PLR` play-action reaction; no `PUR` angles | Assign Man/Zone landmarks + `PLR` delay + `PUR` intercept lead math (§4.1) |
| **CPU Offense** | Single `_cpu_throw_t` timer & basic run flag | Feels robotic when playing defense; no read progression or `BCV` | 3-read QB progression + `BCV` gap-scoring RB steering + situational 4th-down matrix (§4.2) |
| **Skill Moves** | Basic stun/spin timers | No distance-window gating or `TRK`/`JKM`/`SPM`/`SFA` vs `TAK`/`POW` feedback | Distance-windowed skill duels + MM16-style `SUCCESS/FAIL` feedback meter (§3.5) |
| **3D Players** | Single `player_rigged.glb` scale for all 22 players, basic color overrides | Linemen look identical to WRs; stiff transitions; ball not locked to `Hand` | Position-based body scaling + sculpted pad/facemask silhouette + velocity-matched `AnimationTree` (§2) |
