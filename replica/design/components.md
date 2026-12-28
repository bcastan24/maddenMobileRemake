# Component Specifications — Gridiron Classic Mobile (27-Frame MM16 Parity)

Measured across all **27** reference frames in `replica/screens/`. Implemented natively in SwiftUI (`ios/GridironClassic/DesignSystem/`) using [ThemeTokens.swift](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/ios/GridironClassic/DesignSystem/ThemeTokens.swift) and [CardArtwork.swift](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/ios/GridironClassic/DesignSystem/CardArtwork.swift).

---

## Core Primitives

### MMButton
```
MMButton
  variants  metallic (gunmetal bevel + optional cyan/green/gold bottom accent bar), primary (accent), success, danger, light-framed (modal-chrome / on-modal-chrome for PLAYCALL & SELECT AN ACCOUNT), ghost
  sizes     sm 34pt, md 44pt (iPhone touch floor), lg 48pt
  states    default, pressed (scale 0.97), disabled (45% opacity), loading (spinner + label kept)
  tokens    bg surface-raised / accent / success / danger / modal-chrome, border border, radius sm (2pt)
  a11y      SwiftUI Button with .accessibilityLabel, min 44pt touch target on interactive buttons
  used on   S01–S26
```

### MMInput & MMFilterField
```
MMInput
  variants  text (14-char name entry S02b), numeric (Auction bid/BIN), search (Auction search modal)
  sizes     40–44pt height
  states    default, focused (accent-text 1.5pt ring), error (danger-text border + validation hint), disabled
  tokens    bg bg/surface, border border-input, text text, placeholder text-muted, radius sm (2pt)
  a11y      explicit label + character limit / numeric keypad hint
  used on   S02b, S09, S13, S14, S15, S19
```

### MMModalFrame
```
MMModalFrame
  variants  white-framed-dark (4px modal-chrome outer frame around bg/surface interior: S01b SELECT AN ACCOUNT, S16b H2H Matchup, S24 MY GAME REWARDS), silver-framed-playcall (modal-chrome header & yardage footer around black 2x3 grid: S21/S21b PLAYCALL), dark-sheet (S06/S13/S23)
  sizes     landscape compact (440x240pt) to wide playbook (640x320pt)
  states    open, submitting, error, dismissed
  tokens    modal-chrome, on-modal-chrome, bg, surface, shadow pop
  a11y      .accessibilityAddTraits(.isModal) + explicit X / Close / Back control
  used on   S01b, S06, S12b, S13, S16b, S21, S21b, S23, S24
```

---

## Card Artwork, Team Emblems & Domain Components

### MMPlayerPortrait & MMTeamCrest (`CardArtwork.swift`)
```
MMPlayerPortrait & MMTeamCrest
  purpose   Ensures EVERY player card and team card renders crisp visual artwork (never blank icons)
  layers    1) Program/Tier spotlight backdrop (Ultimate Freeze ice, Most Feared storm, TOTW emerald, Legend gold rays)
            2) Athletic uniformed player cutout wearing exact team primary/secondary jersey, shoulder pads, helmet + stripe + facemask, and bold jersey number
            3) Optional cached real athlete headshot (AsyncImage w/ URLCache) layered cleanly when online
            4) TeamCrest & TeamHelmet vector/Canvas badges for all 32 NFL franchises
  used on   S02, S06, S07, S07b, S07c, S08, S09, S10b, S12, S13, S16, S16b, S18, S19, S20, S22
```

### MMPlayerCard
```
MMPlayerCard
  variants  lineup-slot (78x108pt), pack-strip (104x144pt w/ HIGH chevron), auction-column (104x144pt + timer & price rows), full-flippable (180x246pt front + 9-stat back)
  states    bronze, silver, gold, elite (glow-elite), master (glow-master); front, back (Y-flip), HIGH upgrade badge, non-auctionable lock, empty dashed slot
  tokens    metallic border, bottom dark nameplate (firstName in tier color, lastName bold condensed white), 4 vertical tier pips, tier bottom glow stripe
  used on   S07, S07b, S07c, S08, S09, S10b, S12, S13, S14, S15
```

### MMTeamPickerCard (`S02`)
```
MMTeamPickerCard
  layout    4-column horizontal card row over stadium turf
  parts     Top 58% solid team-primary block + centered TeamCrest; Middle 22% black city (muted) + nickname (bold white); Bottom 20% bordered SELECT button
  used on   S02
```

### MMTopBar & MMSidebarDrawer (`S03`, `S05`–`S20`)
```
MMTopBar
  variants  main-mode ([≡] + Title + Flame Stamina Bar + countdown pill + Coins + Cash + Mail/Trophy/More + 2px mode-colored bottom line), sub-screen ([←] + Title + Team Crest/OVR + LV/XP + OFF/DEF/ST or SEARCH/SELL)
  height    46pt sticky bar inside horizontal safe area
MMSidebarDrawer
  width     216pt left overlay w/ trapezoidal grab handle, Team OVR + LV/XP header, 4px colored mode stripes (Gold Live Events, Red H2H, Green Season, Blue/Cyan Leagues, White active My Team w/ red badge)
```

### MMStorePackTile (`S11`) & MMSetCard (`S10`)
```
MMStorePackTile
  parts     Diagonal corner sash (NEW gold / #1 ITEM blue), top-right [i] button, pack art, title + 0/N purchase cap, description, dual Cash (green bottom bar) & Coins (gold bottom bar) buttons (red price when unaffordable)
MMSetCard
  parts     Reward art banner, [↻] REPEATABLE green/white tag, title & description, bottom PROGRESS bar + red (!) or green (✓) fraction
```

### MMPlaycallModal (`S21`, `S21b`)
```
MMPlaycallModal
  chrome    modal-chrome silver frame + header (PLAYCALL or << CATEGORY, ▪ Suggested | ▪ Play Type | ▪ Formation, FLIP toggle w/ black square, [?]) + footer (1st & 10 + horizontal yardage ruler 10 20 30 40 w/ blue ball triangle & orange 1st-down band + ★ OFFENSE PERSONNEL)
  grid      2x3 black play cards w/ white dot/square formation, white blocking T-bars, red primary / yellow secondary / blue checkdown arrows, PASS (cyan) / RUN (green) / ST (gold) tag, yellow SUGGESTED corner sash
```

### MMGameplayHUD & MMFanKickMeter (`S22`, `S22-passing`, `S22-kicking`)
```
MMBroadcastScorebug
  parts     Brand wordmark | Away logo + score + 3 timeout bars | Home logo + score + 3 timeout bars | QTR | Stopwatch Clock | Play Clock | White [||] Pause
MMReceiverPassBadge
  colors    Y (warning-text), X (accent-text), B (danger-text), A (success-text), LB (#FB923C) — projected over 3D receivers via SCNView.projectPoint
  actions   Tap = lob arc, Hold+Drag = directional lead bullet; paired w/ THROW AWAY, SKILL MOVE, Switch Player, Virtual Thumbstick
MMFanKickMeter
  geometry  Inverted 90° translucent wedge anchored at bottom-center with radial bright green fill, sweeping white needle + stitched football tip, flanked by <<< DRAG TO AIM / >>> DRAG TO AIM
```
