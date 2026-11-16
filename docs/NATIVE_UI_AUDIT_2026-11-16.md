# CareNest native UI audit — 16 November 2026

## Platform conformance verdict

**Provisional pass for the inspected iPhone presentation; interaction conformance remains unverified.** The login and shared controls render as a coherent mobile interface in both appearances. Preserve the established Bauhaus square controls, typography, borders, and palette. Their visual styling is intentional; the actionable issues below concern access, meaning, and interaction.

The recovery link removes the minimum touch target, and the login decoration does not explicitly honor Reduce Motion. These are specific departures from the iOS reference. Edge-swipe navigation, VoiceOver traversal, keyboard avoidance, and authenticated workflows have not been verified on the simulator. This is not a release-wide conformance certification.

## Scope and health score

Source baseline: `4306cbdf`. Scope: login, notification preferences, shared Bauhaus switches and slider theme, navigation shell, and the preceding polish regression coverage. The actual development app was launched on iPhone 18 Pro simulator `0819038A-3D25-480C-94BA-B8F1C64613EC`. Controls were additionally rendered in an unauthenticated temporary preview.

Scores use the Impeccable native audit's 0–4 rubric. They are provisional judgments about this scope, not measurements of the whole app. Performance and adaptivity have particularly limited runtime evidence.

| Dimension | Score | Evidence and limitation |
| --- | --- | --- |
| Accessibility | 2/4 | Shared switch semantics and large-text coverage improved; login contrast, target size, labels, and motion still need work. |
| Performance | 3/4 | Lazy tab construction and thumbnail regression coverage are positive; no device frame, startup, memory, or binary-size profiling was performed. |
| Appearance & theming | 3/4 | Light/dark controls preserve the design system; the login recovery link misuses bright primary color for small text. |
| Platform conformance | 3/4 | Inspected layouts and shared target sizes are sound; recovery-link sizing and login motion remain exceptions. System gestures are unverified. |
| Adaptivity | 2/4 | Preview labels wrap cleanly at 2× and targeted layout tests pass; iPad, landscape, Split View, and keyboard scenarios remain unverified. |
| **Total** | **13/20** | **Acceptable — significant work needed in the remaining accessibility gaps.** |

Six findings: **0 P0, 3 P1, 2 P2, 1 P3**. No task-blocking defect was demonstrated in the inspected scope. Prioritize the recovery link and password control, then motion and slider semantics.

## Findings by severity

### P1 — Recovery link has insufficient light-mode contrast

- **Location:** `lib/app/features/auth/views/login_view.dart:314`; color definitions in `lib/app/shared/constants/bauhaus_design.dart:6` and the light color scheme.
- **Category:** Accessibility / theming.
- **Evidence:** Small recovery-link text uses `BauhausDesign.primary` (`#FFC300`) on the form's pale surface (`#FFFCF5`). Calculated contrast is approximately **1.57:1**, below the 4.5:1 normal-text criterion. Login captures support the visible concern.
- **Impact:** Users with low vision or viewing the screen in bright conditions can miss account recovery.
- **Recommendation:** Use a semantic foreground with sufficient contrast in each appearance, retaining the underline and Bauhaus palette. Do not substitute bright yellow for small foreground text on pale surfaces.
- **Suggested command:** `$impeccable colorize`.

### P1 — Password visibility action has no accessible name

- **Location:** `lib/app/features/auth/views/login_view.dart:271`.
- **Category:** Accessibility.
- **Evidence:** The suffix `IconButton` contains eye/eye-slash icons without a tooltip or semantic label. The shared text field passes the suffix through unchanged.
- **Impact:** A screen-reader user cannot reliably discover the action's purpose or whether activating it will show or hide the password.
- **Guideline:** Interactive controls need meaningful accessible names and state/action information.
- **Recommendation:** Supply localized, state-dependent “Show password” / “Hide password” labels and inspect the resulting semantics node. Verify with VoiceOver after implementation.
- **Suggested command:** `$impeccable harden`.

### P1 — Recovery link explicitly shrinks its touch target

- **Location:** `lib/app/features/auth/views/login_view.dart:302`.
- **Category:** Accessibility / platform conformance.
- **Evidence:** `minimumSize: Size.zero`, `MaterialTapTargetSize.shrinkWrap`, and only four logical pixels of vertical padding remove the normal minimum target around small text. A runtime hit-rectangle measurement was not performed.
- **Impact:** The account-recovery action is harder to hit, especially for users with limited dexterity.
- **Guideline:** iOS requires at least 44×44 pt; the shared CareNest contract uses a 48 logical-pixel floor.
- **Recommendation:** Restore a minimum 48-high hit area while preserving the compact visual text treatment. Verify edge taps and large-text layout.
- **Suggested command:** `$impeccable harden`.

### P2 — Login decoration has no explicit Reduce Motion handling

- **Location:** `lib/app/shared/widgets/bauhaus_liquid_animation.dart:24`; used at `lib/app/features/auth/views/login_view.dart:93`, with an entrance slide at line 126.
- **Category:** Accessibility.
- **Evidence:** The decoration starts a repeating 20-second animation unconditionally and has no media-query branch to stop or replace motion. Login also has an entrance slide without an explicit reduced-motion alternative. Flutter's default animation behavior alone does not establish a suitable static presentation for a repeating decoration.
- **Impact:** Motion-sensitive users cannot rely on their system preference producing a still login surface.
- **Guideline:** Honor Reduce Motion; use a static treatment or restrained crossfade.
- **Recommendation:** Render a stable decorative frame and stop the repeating controller when motion is disabled; suppress the entrance slide. Test preference changes while mounted as well as initial launch.
- **Suggested command:** `$impeccable animate`.

### P2 — Geofence slider lacks explicit purpose and distance semantics

- **Location:** `lib/app/features/notifications/views/notification_settings_view.dart:508`.
- **Category:** Accessibility.
- **Evidence:** “Geofence Radius” and the kilometre value are separate text widgets. The slider has no explicit semantic label association or `semanticFormatterCallback`. Standard slider semantics still provide adjustability; this is not an entirely inaccessible control.
- **Impact:** Screen-reader users may encounter a generic adjustable value without a clear radius label or kilometre unit.
- **Recommendation:** Associate a localized “Geofence radius” label with the slider and format its semantic value as a distance, preserving standard increase/decrease actions. Check for duplicate announcements with VoiceOver.
- **Suggested command:** `$impeccable harden`.

### P3 — Notification settings copy bypasses localization

- **Location:** `lib/app/features/notifications/views/notification_settings_view.dart:91` (save states), line 109 (feedback), line 145 (section title), and line 481 (radius label).
- **Category:** Adaptivity / localization readiness.
- **Evidence:** Labels and feedback are hardcoded English rather than ARB-backed strings. Only `lib/l10n/app_en.arb` is currently supplied, so no shipped translation failure was demonstrated.
- **Impact:** These strings will be missed when additional locales are introduced and cannot participate in the existing localization workflow.
- **Recommendation:** Move copy into ARB entries, including parameterized distance values and accessible labels, regenerate, and verify long-string layouts.
- **Suggested command:** `$impeccable harden`.

## Patterns and positive findings

The remaining gaps occur where individual screens override shared defaults: raw accent text color, shrinking a button target, unlabeled icon actions, and animation without preference handling. Shared controls should carry the interaction contract; their call sites must supply meaningful labels.

- `BauhausSwitch` preserves 56×32 painted geometry with a 48-high interaction area, toggled/enabled semantics, keyboard activation, focus treatment, and reduced-motion behavior covered by tests.
- Light and dark preview captures show distinct on/off thumb positions, themed text, square slider geometry, and 2× labels wrapping without overlapping controls. Disabled controls remain visibly differentiated.
- The preview's “Focused (tab to it)” text is a fixture label, not evidence that keyboard focus was active in the screenshot.
- The navigation shell uses safe-area padding, selected semantics, label-aware layout, and lazy construction of visited tabs. Its continued bottom-bar layout at wide widths is a follow-up design question, not a confirmed tablet defect.
- The source and tests support thumbnail sizing and improved shared-layout adaptivity. This does not establish measured runtime performance.
- The preview's earlier `No Overlay widget found` exception was caused by its temporary `MaterialApp.builder` structure. Switching to `home` restored the Navigator/Overlay. It is excluded from production findings.

## Verification record and limits

- `flutter analyze --no-pub`: **no issues**, recorded before the simulator pass in `polish-final-analysis.log`.
- Full Flutter suite: **853 tests passed**, recorded in `polish-full-tests.log`.
- Focused switch, adaptive-feedback, navigation, and thumbnail suite: **41 tests passed** after preview correction.
- Actual development app: login captured in light and dark appearances.
- Temporary preview: shared switches and slider captured in light and dark, including explicit `TextScaler.linear(2.0)` rows. This does not demonstrate system Dynamic Type across the entire app or the authenticated notification screen.
- Orca interaction was blocked: `get-app-state` returned `permission_denied` even though the permission query reported Accessibility and Screenshots as granted. Simulator taps, slider drags, VoiceOver, and broader navigation interaction were not performed.
- No iPad, landscape, Split View, hardware performance, or Android runtime pass is claimed. Authenticated settings save behavior was not exercised.
- The preview process exited and its temporary source was removed. No application source changes were retained during report finalization, so prior app validation remains applicable.

Local evidence resides in `/private/tmp/oacp-501/bd917940/run-VUqTG0/opencode/` and is not a durable repository artifact:

| Artifact | Scope |
| --- | --- |
| `ios-03-launch.png` | Actual development login, light |
| `ios-04-dark.png` | Actual development login, dark |
| `ios-16-controls-light.png` | Corrected controls preview, light and 2× rows |
| `ios-15-controls.png` | Corrected controls preview, dark and 2× rows |
| `polish-final-analysis.log` | Analyzer result |
| `polish-full-tests.log` | Full suite result |

## Recommended actions

1. **P1 — `$impeccable colorize`:** Correct recovery-link foreground contrast in both appearances.
2. **P1/P2/P3 — `$impeccable harden`:** Restore the recovery target; label password visibility and slider values; move notification copy into ARB.
3. **P2 — `$impeccable animate`:** Honor Reduce Motion on the login decoration and entrance.
4. **Verification — `$impeccable audit`:** Repeat screen-reader and touch interaction checks when simulator access works, and expand to iPad, landscape, keyboard, and authenticated flows before claiming broader conformance.
5. **Final — `$impeccable polish`:** Check the completed fixes against both appearances while preserving the existing Bauhaus system.

These follow-up commands can be run individually or together. Re-run `$impeccable audit` after fixes to reassess the score.
