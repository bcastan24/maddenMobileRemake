# Component Specifications — Gridiron Classic Mobile (iOS SwiftUI Landscape)

Measured directly from [S05-live-events-map.png](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/screens/S05-live-events-map.png), [S07-manage-lineup.png](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/screens/S07-manage-lineup.png), [S12-pack-opening.png](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/screens/S12-pack-opening.png), [S13-auction-house.png](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/screens/S13-auction-house.png), and [S22-gameplay-reference.png](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/replica/screens/S22-gameplay-reference.png).

Implemented natively in SwiftUI (`ios/GridironClassic/DesignSystem/`) using [ThemeTokens.swift](file:///c:/Users/messi/.gemini/antigravity/scratch/madden-mobile-clone/ios/GridironClassic/DesignSystem/ThemeTokens.swift) and mirrored in the `/design` landscape iPhone preview harness.

---

## Core SwiftUI Primitives

### MMButton (`MMButton.swift`)
```
MMButton
  variants  metallic (gunmetal bevel + optional cyan/green bottom bar), primary (accent), success, danger, ghost
  sizes     sm 34pt, md 44pt (iPhone touch floor), lg 48pt
  states    default, pressed (scale 0.97 + highlight), disabled (45% opacity), loading (ProgressView + preserved label)
  tokens    bg surface-raised / accent / success / danger, border border (1pt metallic), radius sm (2pt) or md (3pt), font sm condensed uppercase
  a11y      SwiftUI Button with .accessibilityLabel, min 44pt hit area on primary interactive targets
  used on   All screens (S01–S26)
```

### MMInput & MMFilterField
```
MMInput
  variants  text, numeric, picker
  sizes     40pt–44pt height
  states    default, focused (accent-text 1.5pt border), error (danger-text border + message), disabled
  tokens    bg surface, border border-input, text text, placeholder text-muted, radius sm (2pt)
  a11y      explicit label + .accessibilityValue / error hint
  used on   S09, S13 (Search Modal), S14, S15 (Post Auction), S19, S26
```

### MMModalDialog
```
MMModalDialog
  variants  info, confirm (Bid/BIN/Purchase), celebration (Level-Up / Pack Pull)
  sizes     compact landscape sheet (380x260pt) or wide modal (540x310pt)
  states    open, submitting, error, dismissed
  tokens    bg surface-raised, 1.5pt metallic border, shadow pop, radius md (3pt)
  a11y      .accessibilityAddTraits(.isModal), Escape/Back dismiss button
  used on   S04, S06, S11, S14, S23, S24
```

### MMToastBanner
```
MMToastBanner
  variants  info, success (Set Ready / Item Sold), warning (Outbid Alert), danger
  sizes     compact floating top-right banner (max 340pt)
  states    entering, visible, dismissed
  tokens    bg surface-raised, 3pt left stripe (accent-text / success-text / warning-text / danger-text), shadow pop, radius sm
  a11y      UIAccessibility.post(.announcement) on arrival
  used on   S03, S13, S16, S19, S25
```

---

## MM16 Landscape Domain Components

### TopResourceHUD (`MMTopBar`)
```
TopResourceHUD
  variants  main-map ([≡] + Screen Title + Flame Stamina Bar + Coins + Cash + Mail/Trophy/Settings), lineup-sub ([←] + Title + Team OVR Crest + LV/XP Bar + OFF/DEF/ST OVR), auctions ([←] + Title + SEARCH/SELL + Coins)
  sizes     46pt fixed top chrome bar across full landscape safe-area width
  states    default, low-stamina (amber pulse + "+" refill), regenerating (live mm:ss timer), loading
  tokens    gunmetal gradient (surface-raised -> surface), 1pt top/bottom metallic bevel, warning-text stamina bar & coins, success-text XP & cash
  a11y      grouped accessibility elements with numeric voiceover readouts
  used on   S03, S05, S07, S09, S10, S11, S13, S16, S18, S19
```

### SidebarNav (`MMSidebarDrawer`)
```
SidebarNav
  variants  collapsed (off-screen), expanded (220pt left overlay drawer over carbon weave)
  sizes     220pt width, full landscape height
  states    open, closed, active-mode (colored 4pt vertical bar: gold Live Events, blue H2H, green Season, cyan Leagues), badge-count (crimson circle)
  tokens    bg surface, border-r border, compact player crest + LV/XP header at top
  a11y      swipe-left or tap scrim to dismiss
  used on   S03 and all Hub screens
```

### PlayerCard (`MMPlayerCard`)
```
PlayerCard
  variants  lineup-slot (84x116pt sharp), pack-strip (108x148pt with optional HIGH upgrade badge), auction-column (108x148pt + countdown & price footer), full-flippable (180x246pt front + back 9-stat grid)
  sizes     portrait ~3:4 ratio, sharp 2pt corner radius
  states    bronze, silver, gold, elite, master; front, back (Y-flip), high-upgrade-badge (green chevron + HIGH), non-auctionable lock, empty-slot (dashed formation target)
  tokens    metallic outer border, dark bottom nameplate (first name in tier color, last name bold white condensed caps), top-right bold OVR + POS, 4 vertical square tier pips on bottom-right, tier bottom glow stripe
  a11y      "86 OVR WR Brandon Marshall, Elite tier, double-tap to flip"
  used on   S07, S08, S09, S10, S12, S13, S14, S15
```

### TierBoostPill & UpgradeBadge (`MMTierPills`)
```
TierBoostPill
  variants  tier-pips (4 vertical squares), high-upgrade (dark turf badge + green chevron + HIGH), boost-pill (+2 SPD / +5 AWR)
  sizes     compact badge overlaid on card corner
  states    static, glowing (elite/master)
  tokens    tier-* / turf + success-text, mono bold xs
  a11y      text label always paired with icon/color
  used on   S07, S08, S10, S12, S13
```

### FilterSearchModal (`MMAuctionSearchModal`)
```
FilterSearchModal
  variants  binder-filter, ah-search (Player Name, OVR Rating min/max, Team, Position, Tier, Price, Reset)
  sizes     centered landscape modal (560x310pt)
  states    default, active-filters, reset
  tokens    bg surface-raised, border border, accent-text cyan header underline
  a11y      labeled fields & picker wheels
  used on   S09, S13
```

### SetSlotCard (`MMSetSlotTile`)
```
SetSlotCard
  variants  empty, eligible, filled, locked (lineup-protected)
  sizes     78x102pt sharp card slot
  states    unfilled (dashed border-input), eligible (accent-text border), filled (green check + card art), locked
  tokens    bg surface, radius sm (2pt)
  a11y      announces requirement & fill state
  used on   S10
```

### PlayDiagramCard (`MMPlayDiagramCard`)
```
PlayDiagramCard
  variants  run, short-pass, long-pass, play-action, special-teams, defensive-man/zone/blitz
  sizes     156x108pt in 2x3 playbook grid
  states    default, selected (2pt accent-text border), countered (danger badge)
  tokens    bg turf / dark tactical grid, warning-text primary route, accent-text secondary route, bottom field-position ruler + personnel label
  a11y      "PA Crossers, Singleback Ace, Play Action"
  used on   S21
```

### GameplayControls (`MMScorebug` & Touch HUD)
```
GameplayControls
  components  BroadcastScorebug (top bar: wordmark, Team 1 + score + 3 timeout pips, Team 2 + score + 3 pips, DRIVE / QTR / CLOCK, [||] Pause), VirtualThumbstick (bottom-left translucent circle), SkillMoveButton (bottom-right circular action / swipe zone / HOLD TO STRAFE), ReceiverPassBadges (floating translucent Y / X / LB / A circles over receivers), KickingMeter (bottom-center arc/bar)
  states      pre-snap, live-play (QB/runner/defense), kicking, paused
  tokens      bg bg/80 translucent glass, border-input ring, crisp white/gold condensed numerals
  used on     S22, S23
```
