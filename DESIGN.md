---
name: "Dark Kinetic Terminal"
description: "Sharp-edged dual-mode (dark obsidian & light daylight) hardware terminal design system with acid-lime/olive-lime telemetry accents, electric cobalt, safety orange, and tactile 0px modular panels."
---

# Design System Specification

## Overview

Dark Kinetic Terminal reimagines the **Onboard Care Co** employee portal as a high-precision, sharp-edged (`0px` radius) mobile hardware command deck. Built for Android and iOS Flutter deployments, it supports both **Dark Mode** (obsidian and gunmetal panels with acid-lime telemetry highlights) and **Light Mode** (high-contrast daylight paper surfaces with deep olive-lime, electric cobalt, and safety-orange accents) so primary data, badges, and switches remain unmistakable in both modes.

## Colors

Dual-mode semantic palettes (`light:` and `dark:`) pair seamlessly via `light-<role>` and `dark:dark-<role>` tokens alongside legacy `term-*` aliases. Dark mode uses deep obsidian surfaces (`#0E0E0E` / `#171717`) with **Acid Lime** (`#CCFF00`), while light mode uses crisp daylight surfaces (`#F5F5F0` ground, `#FFFFFF` panels, `#E6E6DF` containers, `#18181B` hardware borders) paired with high-contrast **Deep Tactical Lime** (`#3F5400` with `#FFFFFF` text) and **Acid Lime Container** (`#CCFF00` with `#111111` ink) so primary data, badges, and switches remain unmistakable in both modes.

```yaml
colors:
  term-bg: "#0E0E0E"
  term-panel: "#171717"
  term-card: "#1F1F1F"
  term-line: "#333333"
  term-lime: "#CCFF00"
  term-cobalt: "#2550EB"
  term-orange: "#FF4D00"
  term-text: "#F2F2F2"
  term-muted: "#A3A3A3"
  light:
    primary: "#3F5400"
    on-primary: "#FFFFFF"
    primary-container: "#CCFF00"
    on-primary-container: "#111111"
    secondary: "#1A49E5"
    on-secondary: "#FFFFFF"
    tertiary: "#AE3200"
    on-tertiary: "#FFFFFF"
    error: "#BA1724"
    on-error: "#FFFFFF"
    background: "#F5F5F0"
    on-background: "#111111"
    surface: "#FFFFFF"
    surface-container: "#E6E6DF"
    on-surface: "#111111"
    on-surface-variant: "#3F3F46"
    outline: "#18181B"
  dark:
    primary: "#CCFF00"
    on-primary: "#0E0E0E"
    primary-container: "#283500"
    on-primary-container: "#CCFF00"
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
```

## Typography

**Archivo** delivers bold, condensed geometric authority for headers and shift titles, while **JetBrains Mono** anchors live timers, shift codes, telemetry labels, and financial figures with crisp tabular alignment.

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

## Layout & Spacing

A strict `0px` sharp-edged modular grid built for `390px` mobile viewports with `14px` outer gutters and `8px–12px` inter-module gaps.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
```

## Elevation & Depth

Zero soft shadows. Hierarchy is conveyed via crisp `1px` and `2px` sharp borders (`#333333` / `#CCFF00` in dark mode; `#747A60` / `#506600` in light mode) and surface value stepping (`#0E0E0E` → `#171717` → `#1F1F1F` in dark mode; `#FCF9F8` → `#F6F3F2` → `#EAE7E7` in light mode).

## Shapes

Strictly `0px` sharp edges across every container, button, badge, input, and toggle.

```yaml
rounded:
  sm: 0px
  DEFAULT: 0px
  md: 0px
  lg: 0px
  xl: 0px
  full: 0px
```

## Motion & Micro-interaction

Mechanical, immediate, hardware-like transitions: staggered upward module reveals (`320ms cubic-bezier(0.2, 0, 0, 1)`), 2px downward key depression on tap (`80ms`), blinking status LEDs, and smooth segmented progress fills.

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

## Voice & Content Strategy

- **Telemetry First**: Uppercase monospace micro-labels (`MON 21 DEC • SHIFT READY`, `ID: 2048`), direct action verbs (`CLOCK IN`, `MANAGE →`, `EXECUTE`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Toggle** → `@components/toggle.html` — `toggle-standard`, `toggle-label`, `toggle-description`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`

## Do's and Don'ts

- **Do**: Keep every corner strictly `0px` (`rounded-none`), and pair `light-*` with `dark:dark-*` semantic tokens for dual-mode support.
- **Don't**: Use rounded pills, soft drop shadows, or hardcoded colors outside the `light:` / `dark:` / `term-*` token sets. 
