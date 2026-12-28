# Bug Report Log — Gridiron Classic Mobile

Last updated: 2026-12-28

---

### BUG-001: Missing `CoreGraphics` import for `CGPoint.zero` default parameter
- Severity: S3
- Flow / case: F02 / F02-H1 (build-time warning under Swift 5 / error under Swift 6)
- Screen: S22
- Build: `ios-ipa.yml` (Xcode 26.6)
- Steps
  1. Run `xcodebuild archive` on `GridironClassic`.
- Expected: `FootballSimEngine.swift` compiles with zero warnings.
- Actual: `warning: static property 'zero' cannot be used in a default argument value because 'CoreGraphics' was not imported by this file` at `FootballSimEngine.swift:209:84`.
- Evidence: CI log line `FootballSimEngine.swift:209:84`.
- Suspected cause: Only `Foundation` and `Combine` were imported in `FootballSimEngine.swift`.
- Status: fixed (added `import CoreGraphics` in `ios/GridironClassic/Engine/FootballSimEngine.swift`)

---

### BUG-002: Invalid `.frame(maxWidth: .infinity, height: 146)` SwiftUI modifier in `LeaguesHubView`
- Severity: S1 (blocks `.ipa` compilation)
- Flow / case: F09 / F09-H1
- Screen: S19
- Build: `ios-ipa.yml` (Xcode 26.6)
- Steps
  1. Archive `GridironClassic` in Xcode 26.6.
- Expected: `hubTile` compiles cleanly with equal-width stretched flexible height.
- Actual: `error: extra argument 'height' in call` at `LiveEventsAndModesView.swift:786`.
- Evidence: CI log line `LiveEventsAndModesView.swift:786:49`.
- Suspected cause: Mixed `maxWidth:` (flex frame overload) with `height:` (fixed frame overload).
- Status: fixed (changed to `.frame(maxWidth: .infinity, minHeight: 146, maxHeight: 146)` in `ios/GridironClassic/Views/LiveEventsAndModesView.swift`)

---

### BUG-003: `DragGesture` `CGSize` passed directly to `CGPoint` parameter in `throwPass`
- Severity: S1 (blocks `.ipa` compilation)
- Flow / case: F02 / F07 / F08
- Screen: S22
- Build: `ios-ipa.yml` (Xcode 26.6)
- Steps
  1. Archive `GridironClassic` in Xcode 26.6.
- Expected: Receiver button drag gesture converts `DragGesture.Value.translation` (`CGSize`) to `CGPoint`.
- Actual: `error: cannot convert value of type 'CGSize' to expected argument type 'CGPoint'` at `PlaybookAndGameplayView.swift:411:83`.
- Evidence: CI log line `PlaybookAndGameplayView.swift:411:83`.
- Suspected cause: Passed `val.translation` directly instead of `CGPoint(x: val.translation.width, y: val.translation.height)`.
- Status: fixed (converted `val.translation` explicitly in `ios/GridironClassic/Views/PlaybookAndGameplayView.swift`)

---

### BUG-004: Ambiguous `.spring(...)` animation call under Xcode 26 SwiftUI SDK
- Severity: S1 (blocks `.ipa` compilation)
- Flow / case: F03 / F03-H1 & S08 card flip
- Screen: S12, S08
- Build: `ios-ipa.yml` (Xcode 26.6)
- Steps
  1. Archive `GridironClassic` in Xcode 26.6.
- Expected: `withAnimation(.spring(...))` resolves cleanly.
- Actual: `error: ambiguous use of 'spring(response:dampingFraction:blendDuration:)'` at `StoreAndSetsView.swift:253:48`.
- Evidence: CI log line `StoreAndSetsView.swift:253:48`.
- Suspected cause: Xcode 26 SDK `Animation.spring` overload ambiguity when unprefixed inside `withAnimation(...)`.
- Status: fixed (replaced `.spring(...)` across `StoreAndSetsView.swift` and `LineupAndBinderView.swift` with explicit `Animation.easeOut(duration: 0.28)` / `Animation.easeInOut(duration: 0.32)`)

---

### BUG-005: `Set.insert` non-Void return inside `withAnimation` closure causing generic `Result` conflict
- Severity: S1 (blocks `.ipa` compilation)
- Flow / case: F03 / F03-E1
- Screen: S12
- Build: `ios-ipa.yml` (Xcode 26.6)
- Steps
  1. Archive `GridironClassic` in Xcode 26.6 after BUG-001..004 fixes.
- Expected: `withAnimation(Animation.easeOut(duration: 0.28)) { _ = revealedIndices.insert(idx) }` resolves generic `Result == Void`.
- Actual: `error: conflicting arguments to generic parameter 'Result' ('Void' vs. '(inserted: Bool, memberAfterInsert: Int)')` at `StoreAndSetsView.swift:253:33`.
- Evidence: CI log line `StoreAndSetsView.swift:253:33`.
- Suspected cause: Single-statement closure implicitly returned `Set<Int>.insert`'s `(inserted: Bool, memberAfterInsert: Int)` tuple instead of `Void`.
- Status: fixed (discarded return value with `_ = revealedIndices.insert(idx)` in `ios/GridironClassic/Views/StoreAndSetsView.swift` and hardened `selectedIds` mutations in `ios/GridironClassic/Views/LineupAndBinderView.swift`)
