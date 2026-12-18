# Admin Command Desk, Onboarding Redesign & Transport Encryption — Work and Verification Report

**Date**: 2026-12-18
**App repo**: `ErBishalBudhathoki/CareNest` (branch `main`)
**Backend repo**: `ErBishalBudhathoki/CareNest_backend` (branches `dev` / `main`)

Related docs: [Security Guidelines](../SECURITY.md) · [Design System](../DESIGN.md) · [Documentation README](./README.md) · [Obsidian Vault Home](../OBSIDIAN_VAULT_HOME.md)

---

## 1. Summary

| Area | Outcome | Commits |
|---|---|---|
| Admin Command Desk launcher + setup checklist + Quick Actions | Redesigned, shipped on app `main` | `17abdd92` |
| Employee onboarding welcome + 6-step stepper | Redesigned | `ef2cd126` |
| Transport hardening (CA pinning for PDF/images, `wss://` socket, PII out of URLs) | Implemented and verified live | `d87dce26` (app) · `eb30acc`, `249faa2` (backend) |
| Transport audit logging + encryption guard tests | Added; live proof collected | `5fa5bc75` |
| Backend critical/high npm advisories | Cleared (`mongodb` 7, `zod` 4, `firebase-tools` 16) | `fd29517` |

App tests: **919/919 pass**, `flutter analyze` clean.
Backend tests: **1428/1428 pass**; dev deploy green; `dev` merged to `main`.

---

## 2. Admin UI redesign

### 2.1 Command Desk launcher (`/command-desk`)

- New guarded route `Routes.commandDesk` (`app_routes.dart`, `app_pages.dart`, `adminOnlyRoutes`).
- **Feature registry** — `lib/app/features/admin/command_desk/command_desk_registry.dart`: the single source of truth for 56 admin actions across 7 domains (`CommandDeskDomain` with title, icon, Bauhaus role colour). Destinations are named routes, screen builders or custom flows. Flags: `requiresNdisRegistration` (SIL Management, NDIS Claiming, Price Change Consents), `requiresInvoicingEmail` (the four invoice-generation actions), `devOnly` (API Usage).
- Fixes carried in the registry: the mislabelled "Add Client" tile is now **Generate Invoices**; **Enhanced Invoice** uses its own route; orphan features surfaced (Payment Settings, Team Dashboard, Offline Sync, Notification Settings); the admin **Bank Details** tile now opens organisation scope (employees' personal-scope bank details are untouched).
- **Launcher view** — `command_desk/views/command_desk_view.dart`: search over all actions, recents pills (id-based, `command_desk_prefs.dart`), domain chip rail (selected chip in domain colour), flat 2-column grid of 3D-icon cards per domain.
- **Shared tile** — `command_desk/widgets/command_desk_tile.dart` (`grid` + `compact` variants) with DESIGN.md role colours (`BauhausDesign.primary/secondary/info/accent/…`) and `readableOnColor` contrast, 2px ink border, hard shadow, sharp corners; inverted NDIA/SETUP status tag; `Semantics` label on the lock.
- **Gating helper** — `command_desk/command_desk_launcher.dart` (`launchCommandDeskItem`): NDIA lock dialog → invoicing-email setup sheet → recency record → open → refresh providers. Used by both the launcher and the home Quick Actions.
- **3D icons** — `assets/icons/command_desk_3d/` (59 PNGs: Microsoft Fluent Emoji 3D — MIT; 3dicons — CC0; licences in `NOTICE.txt`), mapped per item in `command_desk_icons.dart`; registered in `pubspec.yaml`.

### 2.2 Admin home (`admin_dashboard_view.dart`)

- Removed the old inline accordion desk (`bauhaus_command_center.dart`, `command_center_test.dart` deleted).
- Added the **Finish setup onboarding card** (`widgets/admin_setup_checklist_card.dart` + `setup_checklist/admin_setup_checklist.dart`): yellow header strip with 3D rocket, `X of Y steps done`, rigid segmented progress bar, role-coloured **NEXT** CTA, expandable step rows with 3D icons and status blocks. Steps: organisation profile, NDIS registration status, bank details, invoicing email, first client. Fails open on unknown data; auto-hides when complete. Sits directly after Business Overview, with 24px spacing above and below.
- Added **Quick Actions** grid (Generate Invoices, Invoice List, NDIS Claiming, Schedule, Client List, Add Client, Requests, Payroll Export) using the shared compact tile.
- Restored the **Get Started** section (Add Client / Add Business cards); fixed its dark-theme heading/button contrast (`home_detail_card_widget.dart`).
- Added the **Command Desk** entry card.
- Shared providers: `providers/invoicing_email_setup_provider.dart`, `providers/admin_organization_provider.dart`; shared gate `utils/invoicing_email_gate.dart` + `utils/email_settings_navigation.dart`.
- **Invoice List FAB** now honours the invoicing-email gate (`invoice_list_view.dart`).
- Settings: removed the sort-by-recent toggle (recents strip is always shown).

### 2.3 Employee onboarding redesign

- `onboarding/views/onboarding_welcome_view.dart`: yellow "EMPLOYEE ONBOARDING" header card with 3D ID-card icon, bordered illustration card (no gradient), 3D-icon feature cards, scrollable layout.
- `onboarding/views/onboarding_stepper_view.dart`: each of the 6 stages opens with a role-coloured header card + 3D icon (Personal = action blue, Bank = deep gold, Tax = crimson, Super = teal, Identity docs = deep teal, Training docs = hazard yellow), step tag, `X / 6` counter and a rigid segmented progress bar; gradient page background removed. Form bodies, step logic, success view and submission unchanged.

### 2.4 Tooling

- `baseline-ui` skill installed at `.claude/skills/baseline-ui/SKILL.md` (from `ibelick/ui-skills` → `ibelick/skills`).

---

## 3. Transport encryption hardening

Rule: all app ↔ backend data must be encrypted in transit so a man-in-the-middle cannot read plain data.

### 3.1 Already in place (audited)

- Android `usesCleartextTraffic="false"` (`AndroidManifest.xml`); iOS ATS `NSAllowsArbitraryLoads=false` (`Info.plist`).
- CA-pinned API client — `lib/backend/pinned_http_client.dart`: backend host trusts only Google Trust Services roots R1–R4; all `ApiMethod` verbs route via `_clientFor` (95 calls + multipart `_send`).
- Release builds refuse non-local `http://` base URLs (`lib/config/environment.dart` `checkTransportSecurity`).
- Backend: helmet + HSTS (1y, preload), CSP, CORS allowlist, `trust proxy 1`, Firebase App Check + auth.
- Field-level encryption: ChaCha20-Poly1305 AEAD (`v2:`) for the invoicing-email password only (`encrypt_decrypt.dart`).

### 3.2 Fixed

| Gap | Fix | Files |
|---|---|---|
| Receipt/PDF download used system-trust `http.get` | Route through `PinnedHttpClient.clientForBackendUrl` | `lib/app/shared/utils/pdf/pdf_viewer_io.dart` |
| Backend-hosted images used system trust | `PinnedHttpClient.pinnedHttpClientForBackendUrl` + new `PinnedNetworkImage` provider; `AuthedNetworkImage` / `AuthedCacheManager` use it for backend hosts; third-party URLs stay system trust | `pinned_http_client.dart`, `pinned_network_image.dart`, `authed_network_image.dart` |
| Live-tracking socket hardcoded `http://localhost:3000` | URL derived from `AppConfig.baseUrl` (`https` → `wss`) | `live_tracking_view.dart` |
| Emails in URL paths/queries (proxy/Cloud Run access logs) | **App**: `PiiUrlScrubber` replaces email path segments with `~0`, `~1`… and email query values with `~`, sending originals in the `X-Pii-Segments` header (base64url JSON). Wired into every `ApiMethod` verb. **Backend**: `middleware/piiSegmentRestore.js` restores placeholders into `req.url` before routing, re-parses `req.query`, strips the header, ignores malformed payloads. | `lib/backend/pii_url_scrubber.dart`, `api_method.dart`, `backend/middleware/piiSegmentRestore.js`, `backend/app.js` |

### 3.3 Dependency advisories (backend)

Cleared all critical/high `npm audit` findings (`fd29517`):
`mongodb` ^6.12 → ^7.10.1 (critical SRV-redirect), `zod` ^3.22 → ^4.6.7 (high), `firebase-tools` ^15.11 → ^16.0.1 (dev; fixed `tar`), plus `npm audit fix` for `cross-spawn`, `proxy-addr`, `websocket-driver`.
Remaining: 34 moderate, 3 low. Backend tests 1428/1428 on the new driver.

---

## 4. Verification performed

### 4.1 Automated tests

| Suite | Command | Result |
|---|---|---|
| App analyze | `flutter analyze` | No issues |
| App tests | `flutter test` | **919/919 pass** |
| Backend tests | `cd backend && npm test` | **1428/1428 pass** |
| Transport guards | `test/security/transport_encryption_guard_test.dart` | 9/9 pass |
| PII scrubber | `test/backend/pii_url_scrubber_test.dart` | 4/4 pass |
| Pinned client / image | `test/backend/pinned_http_client_test.dart`, `pinned_network_image_test.dart` | pass |
| Backend PII middleware | `backend/tests/middleware/piiSegmentRestore.test.js` | 6/6 pass |

**Transport guard tests** assert: Android cleartext blocked in every manifest; iOS ATS strict; no non-local `http://` URLs in `lib/`; every `ApiMethod` verb routes through `_clientFor(r.uri)` with no raw `package:http` top-level calls; direct HTTP/image clients only in allowlisted files; `describeTransport` safety rules.

**Both-theme UI tests** (light + dark) cover the Command Desk recent tile, selected domain chip, grid card role colour + contrast text, Quick Action cards, HomeDetailCard, checklist card header/CTA, onboarding welcome header.

### 4.2 Live emulator audit (dev backend)

A debug-only `[TRANSPORT-AUDIT]` line is emitted per request via `describeTransport` (`lib/backend/transport_audit.dart`), logged from `_clientFor` inside `assert(...)` (absent in release). The logged URL is already PII-scrubbed.

Flow exercised on `emulator-5554` as the org admin: dashboard, Client List, Invoice List, Earnings Dashboard, Staff Onboarding, Team Dashboard, Employee Pay Rates, Financial Intelligence.

| Metric | Result |
|---|---|
| Total audited requests | **44** |
| `scheme=https` | 44/44 |
| `pinned=true` | 44/44 |
| `encrypted=true` | 44/44 |
| Unsafe requests | 0 |
| Emails in request URLs | 0 |

Paths observed included `/api/invoices`, `/api/invoices/stats/<org>`, `/api/earnings/summary|projected|history/~0`, `/api/financial-intelligence/analytics/dashboard/<org>`, `/kpis`, `/cashflow/*`, `/revenue/scenarios`, `/api/config/tax-brackets`, `/api/checkInvoicingEmailKey`, `/api/organization/<org>/clients`, `/api/teams/my-teams`, `/api/user/getUsers/`, `/api/user/photo/~0`, `/api/onboarding/admin/pending`, `/api/initData/~0`, `/api/firebase-auth/sync`.

### 4.3 Manual UI verification (emulator, light + dark)

- Admin home: Get Started, Quick Actions (8 tiles), Finish setup card (collapsed + expanded, 3D step icons, NEXT CTA, no overlap with Get Started, balanced 24px spacing), Command Desk entry card.
- Command Desk: search, domain chips, recents pills, role-coloured cards in both themes, NDIA lock (unregistered org) and unlocked (registered org), email SETUP tags.
- Employee onboarding (end-to-end with a new account joining org code `VPMU72`): welcome → 6 steps → submitted for review.
- Admin account for the same org: dashboard + Command Desk + Staff Onboarding list.

### 4.4 Backend deploys

- `dev` deploy green for `eb30acc`, `249faa2`, `fd29517` (Security & Quality Checks, Tests, Docker, Cloud Run); dev health 200.
- `dev` merged to `main` (fast-forward, both branches kept). The production deploy workflow is expected to stop until the production backend is re-hosted (moving to Oracle / a new GCP service account); the previous Trivy critical gate that blocked it is now cleared.

---

## 5. Re-verification quickstart

```bash
# App
flutter analyze && flutter test
flutter run -d emulator-5554 --flavor development -t lib/main_development.dart --debug \
  --dart-define=ANDROID_MONTHLY_SUBSCRIPTION_ID=carenest_monthly \
  --dart-define=PRODUCTION_URL="https://backend-dev-406509736623.australia-southeast1.run.app/api/" \
  --dart-define=DEVELOPMENT_URL="https://backend-dev-406509736623.australia-southeast1.run.app/api/" \
  --dart-define=ENABLE_DEV_SUBSCRIPTION_RESET=true
adb logcat -s flutter | grep TRANSPORT-AUDIT

# Backend
cd backend && npm test && npm audit
```

---

## 6. Notes & follow-ups

- **Encryption scope**: transport is TLS 1.2/1.3 with GTS-pinned trust; application-layer encryption exists only for the invoicing-email password. Other payloads are plaintext after TLS termination (backend/logs/DB). Field-level encryption across all PII would be a separate design change.
- **Document upload mismatch**: `POST /api/onboarding/documents` rejects the app's document type labels (`"Invalid document type"` for `"Passport / ID"`, `"Invalid expiry date"` null) — onboarding completes only via "Skip for now"; needs backend/app contract alignment.
- **Admin "Pending Onboardings"** returned an empty list for a submitted employee in the same org — backend pending aggregation needs investigation.
- Dev Firebase test accounts created during verification: `onboarding.qa.1218@example.com` (unverified), `erxpeyao@guerrillamailblock.com` (admin, org "Onboard Care Co"), `roiraket@guerrillamailblock.com` (employee).
- Backend branch policy: always push to `dev`, merge to `main` only after dev deploy is green and all app + backend tests pass; never delete `dev` or `main`.
