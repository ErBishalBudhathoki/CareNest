---
name: "Dark Kinetic Terminal"
description: "Sharp-edged obsidian hardware terminal design system with acid-lime telemetry accents, electric cobalt, safety orange, and tactile 0px modular panels."
---

# Design System Specification

## Overview

Dark Kinetic Terminal reimagines the **Onboard Care Co** portal (employee, admin,
client and family surfaces) as a high-precision, sharp-edged (`0px` radius) mobile
hardware command deck. It pairs deep obsidian and gunmetal panels with acid-lime
telemetry highlights, electric cobalt payroll blocks, and safety-orange action
triggers.

This document is the single source of truth for the app's look. The retired Bauhaus
"Neo-Industrial Ledger" parchment system is superseded; its shared widget library
survives as the component set (restyled, see *Component Library*).

Key design attributes:
- **Design Movement:** hardware terminal instrumentation, mechanical and dense.
- **Visual Rhythm:** crisp `1px`/`2px` borders and surface value stepping instead of shadows.
- **Atmosphere:** rigorous night-shift legibility, telemetry labels, live status.

## Colors

High-contrast dark surfaces (`#0E0E0E` / `#171717`) eliminate glare during night
shifts while **Acid Lime** (`#CCFF00`), **Electric Cobalt** (`#2550EB`) and
**Safety Orange** (`#FF4D00`) signal live status, financial summaries and urgent
shift actions. **Error Red** (`#FF4D4D`) is reserved for destructive/failed states.

```yaml
colors:
  term-bg: "#0E0E0E"
  term-panel: "#171717"
  term-card: "#1F1F1F"
  term-line: "#333333"
  term-lime: "#CCFF00"
  term-cobalt: "#2550EB"
  term-orange: "#FF4D00"
  term-red: "#FF4D4D"
  term-text: "#F2F2F2"
  term-muted: "#A3A3A3"
  dark:
    primary: "#CCFF00"
    on-primary: "#0E0E0E"
    secondary: "#2550EB"
    on-secondary: "#FFFFFF"
    tertiary: "#FF4D00"
    on-tertiary: "#0E0E0E"
    error: "#FF4D4D"
    on-error: "#0E0E0E"
    background: "#0E0E0E"
    on-background: "#F2F2F2"
    surface: "#171717"
    surface-container: "#1F1F1F"
    on-surface: "#F2F2F2"
    on-surface-variant: "#A3A3A3"
    outline: "#333333"
  light:
    primary: "#CCFF00"
    on-primary: "#111111"
    secondary: "#2550EB"
    on-secondary: "#FFFFFF"
    tertiary: "#FF4D00"
    on-tertiary: "#111111"
    error: "#FF4D4D"
    on-error: "#FFFFFF"
    background: "#F5F5F3"
    on-background: "#111111"
    surface: "#FFFFFF"
    surface-container: "#EBEBE8"
    on-surface: "#111111"
    on-surface-variant: "#5C5C58"
    outline: "#D8D8D4"
```

## Typography

**Archivo** delivers bold, condensed geometric authority for headers and shift
titles, while **JetBrains Mono** anchors live timers, shift codes, telemetry labels
and financial figures with crisp tabular alignment.

```yaml
typography:
  display-lg:
    fontFamily: "Archivo"
    fontSize: 36px
    fontWeight: 800
    lineHeight: 40px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Archivo"
    fontSize: 24px
    fontWeight: 800
    lineHeight: 28px
    letterSpacing: -0.3px
  headline-lg:
    fontFamily: "Archivo"
    fontSize: 20px
    fontWeight: 700
    lineHeight: 24px
  headline-md:
    fontFamily: "Archivo"
    fontSize: 16px
    fontWeight: 700
    lineHeight: 20px
  body-md:
    fontFamily: "Archivo"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
  body-sm:
    fontFamily: "Archivo"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 18px
  mono-lg:
    fontFamily: "JetBrains Mono"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 28px
  mono-sm:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 700
    lineHeight: 16px
  mono-xs:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 700
    lineHeight: 14px
    letterSpacing: 0.6px
```

**Implemented scale:** `TerminalTheme.textTheme` maps these roles onto Flutter's
`TextTheme` (displayLarge…labelSmall) at the sizes the shipped employee screens
were verified with (hero `displayLarge` 56/800, `headlineLarge` 40/700,
`titleLarge` 20/700, `bodyMedium` 14 mono, `labelSmall` 11 mono +0.88 tracking).
Role names above are the spec vocabulary; the Flutter roles are the implementation.

## Layout & Spacing

A strict `0px` sharp-edged modular grid built for `390px` mobile viewports with
`14px` outer gutters and `8px`–`12px` inter-module gaps.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
```

`BauhausDesign.spaceXs`…`spaceXl` remain the spacing constants (unchanged values);
only colour/typography tokens moved to `TerminalTheme`.

## Elevation & Depth

Zero soft shadows. Hierarchy is conveyed via crisp `1px` and `2px` sharp borders
(`#333333` for standard modules, `#CCFF00` for active telemetry) and surface value
stepping (`#0E0E0E` → `#171717` → `#1F1F1F`). Legacy `BauhausDesign.shadowHard*`
offset shadows are visually inert on dark surfaces and are being removed as screens
are converted.

## Shapes

Strictly `0px` sharp edges across every container, button, badge, input and toggle.

```yaml
rounded:
  sm: 0px
  DEFAULT: 0px
  md: 0px
  lg: 0px
  xl: 0px
  full: 0px
```

Carried-over exceptions (unchanged from the Bauhaus rules):
- **Avatars / profile images are circular** (`ProfileImageWidget`, `CircleAvatar`,
  `circular_profile_image_widget.dart`). Containers around them stay square.
- Minute functional indicators only (live-feed pulse LEDs, active segment dots).
- Pills/stadiums are never acceptable; switches use `BauhausSwitch` (square track).

## Motion & Micro-interaction

Mechanical, immediate, hardware-like transitions: staggered upward module reveals
(`320ms cubic-bezier(0.2, 0, 0, 1)`), `2px` downward key depression on tap (`80ms`),
blinking status LEDs, and smooth segmented progress fills.

```yaml
motion:
  key-press:
    duration: 80ms
    delay: 0ms
    timingFunction: ease-out
  hud-enter:
    duration: 320ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

Implemented as `TerminalTheme.keyPress`, `TerminalTheme.hudEnter`,
`TerminalTheme.hudCurve` and `TerminalTheme.ledBlink`.

## Voice & Content Strategy

- **Telemetry First**: uppercase monospace micro-labels
  (`MON 21 DEC • SHIFT READY`, `ID: 2048`), direct action verbs
  (`CLOCK IN`, `MANAGE →`, `EXECUTE`).

## Do's and Don'ts

- **Do**: keep every corner strictly `0px` (`rounded-none`).
- **Do**: take foreground colours from `Theme.of(context).colorScheme` so light
  mode stays readable; reserve lime for fills and active telemetry.
- **Don't**: use rounded pills, soft drop shadows, or light-mode backgrounds in the
  dark (default) mode. The light variant keeps the same language on light surfaces.

## Component Library

The shared Bauhaus widget library remains the component set — every widget reads
`Theme.of(context).colorScheme`, so swapping the app theme restyles all of them.
Material controls that are not themed to zero radius must never be used directly.

| Need | Use | Never use |
|---|---|---|
| Card / panel | `BauhausCard` | bare `Card` on a non-themed surface |
| Toggle | `BauhausSwitch` | `Switch`, `Switch.adaptive`, `SwitchListTile` |
| Checkbox | `BauhausCheckbox` | `Checkbox`, `CheckboxListTile` |
| Branded CTA | `BauhausActionButton`, `BauhausButton` | `ElevatedButton` for branded actions |
| Icon button | `BauhausIconButton` | bare `IconButton` without the structural border |
| Chip / tag | `BauhausChip` | `Chip` with a pill shape |
| Search field | `BauhausSearchBar` | Material `SearchBar` |
| Text field | `BauhausTextField` | `TextField` with a rounded outline |
| Section header | `BauhausSectionHeader` | plain `Text` headers |
| Empty / error / loading | `BauhausEmptyState`, `BauhausErrorState`, `BauhausLoadingState` | spinner-only Material states |
| Progress | `BauhausProgressIndicator` | rounded progress bars |
| Stat tile | `BauhausStatCard` | rounded metric cards |

Enforcement rules:
- **No legacy palettes.** `AppColors` (retired grey/purple/blue set) must not be
  used; neither should raw `BauhausDesign.<colour>` literals on converted screens —
  use `TerminalTheme.*` tokens or `colorScheme`.
- **No `Colors.grey`.** Muted text is `colorScheme.onSurfaceVariant`; subtle borders
  are `colorScheme.outlineVariant`.
- **No blurred shadows.** Depth is border + surface stepping, never `blurRadius > 0`.
- **No rounded geometry** except the documented avatar / indicator exceptions —
  including the FAB, which is a square block.

## Implementation

- `lib/app/features/home/widgets/terminal_theme.dart` — `TerminalTheme` tokens,
  `themeData` (dark), `lightThemeData` (light variant), `ambient(context)`,
  `textTheme(context)` / `textThemeFrom(scheme)`, `neoMonoStyle`, motion constants.
- `lib/app/shared/constants/themes/app_themes.dart` — `AppTheme.lightTheme` /
  `darkTheme` delegate to `TerminalTheme.lightThemeData` / `themeData`; this is what
  makes the design app-wide through `theme_providers.dart`.
- Employee screens additionally wrap themselves in `TerminalTheme.ambient(context)`
  so they follow the theme mode like every other screen.
- Rollout tracking: `docs/ui/terminal_rollout.md` (checkboxes per screen, generated
  from the admin / employee / client / family flow maps).
- `test/app/shared/constants/design_shape_rules_test.dart` enforces the 0px /
  no-pill rules in CI.