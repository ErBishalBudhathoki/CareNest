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

---

## Addendum — real-device interaction verification (same day)

The earlier "interaction remains unverified" limitation is now superseded for the
scopes below. Both mobile targets were exercised with actual touch/pointer
dispatch, not just static rendering.

### Harness

- **Android:** booted local AVD `Medium_Phone_API_36.1` (1080×2400, 420 dpi),
  installed a fresh `app-development-debug.apk` built with `DEVELOPMENT_URL`,
  and drove it with `adb input tap` / `input text` / `keyevent` plus
  `uiautomator dump` bounds and `screencap`. The InstaBox `android` box was
  inspected but rejected as a test target: no `/dev/kvm`, no emulator binary,
  and no Flutter SDK, so in-box emulation was not viable.
- **iOS:** booted iPhone 18 Pro simulator
  `0819038A-3D25-480C-94BA-B8F1C64613EC` and ran the same gesture suite with
  `flutter test integration_test/... -d <simulator>`. The flavor variant hung
  waiting for the integration-test service extension; the no-flavor variant
  with `--dart-define=DEVELOPMENT_URL=...` passed all checks.
- Temporary harness files were removed after the run; nothing was shipped.

### Verified interactions

| Check | Android | iOS | Result |
| --- | --- | --- | --- |
| Email field tap opens keyboard; typed text accepted | ✅ | — | `mInputShown=true`, text read back from UI dump |
| Password entry masked; eye toggle reveals and icon flips | ✅ | — | dump `password=true` → `false` |
| Password toggle target size | ✅ | — | 126×126 px @ 420 dpi = **48×48 dp**, meets floor |
| Sign-in tap reaches live dev backend | ✅ | — | "Account Not Found" dialog from real API response |
| Dialog dismissal via Back; keyboard dismissed via Back | ✅ | — | `mInputShown=false`, dialog removed |
| Switch tap flips state | ✅ | ✅ | geofence switch true → false |
| Geofence slider drag changes value | ✅ | ✅ | **5.0 km → 8.5 km** on both platforms |
| Settings light and dark rendering | ✅ | ✅ | screenshot captures; no themed-color breakage |

New captures are stored outside the repository at
`/private/tmp/oacp-501/bd917940/run-VUqTG0/opencode/android-ios-evidence/`
(`01-launch.png`, `03-password-hidden.png`, `04-password-revealed.png`,
`05-signin-tapped.png`, `06-settings-light.png`, `07-settings-dark.png` for
Android and `08-ios-test-state.png` for iOS). They are kept out of git because
the repository's pre-commit secret scanner cannot process binary files.

### New findings confirmed on device

- **P2 — Slider semantics announce a bare percentage.** On-device semantics
  reported `label=""`, `value="49%"` for a 5.0 km radius, with
  increase/decrease actions present. A screen reader therefore says "49%"
  rather than "Geofence radius, 5.0 kilometres". This sharpens the existing P2
  finding with runtime evidence from both platforms; no fix has been applied.
- **P2 — Disabled primary action looks enabled.** The notification settings
  bottom action renders full yellow primary styling and hard shadow when
  `onPressed` is `null` ("ALL CHANGES SAVED"). Only the semantics node records
  `enabled: false`. `resolveActionButtonColors` ignores disabled state, so the
  visual state is identical to an active CTA in both appearances. Not changed
  here because it affects every `BauhausActionButton` call site.
- **P3 — Literal `channel(s)` copy reaches users.** The settings screen showed
  "2 channel(s) enabled". Fixed in this pass via a new ARB plural key
  `channelsEnabled` and regenerated l10n; now reads "2 channels enabled" /
  "1 channel enabled".

### Defects fixed in this pass

- **P1 — Password visibility action now has an accessible name.** The toggle
  sets a localized, state-dependent `tooltip` using the already-present
  `showPassword` / `hidePassword` ARB keys. Verified by widget test
  (`tooltip == 'Show password'`). The raw unlabeled button confirmed on the
  original Android UI dump had `content-desc=""` and empty text.

### Environment notes

- A fresh install followed by `pm clear` left the development app on its
  splash image for several minutes; the built-in tap fail-safe did not dismiss
  it while the engine was stalled. This was observed after clearing app data
  on the emulator and is not attributed to the UI fixes above.
- The dev backend root responded 404 in ~9 s (cold start). Sign-in still
  completed and returned an application-level "Account Not Found" response.
- Full suite after the fixes: **853 tests passed**; `flutter analyze --no-pub`:
  **no issues**. The post-fix on-device suite: **4/4 passed on Android** and
  **4/4 passed on iOS**.
