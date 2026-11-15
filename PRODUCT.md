# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Primary: NDIS/disability support workers in the field — clocking in/out with geofencing, recording supports delivered, submitting timesheets. Owners/managers bill and run payroll from those records; admins configure organizations, SIL management, and NDIS claiming setup. Staff use the app daily; participants/clients are managed and scheduled, not first-class daily users (a client-facing dashboard exists; its exact audience scope is an open decision below).

## Product Purpose

CareNest is a comprehensive care management and invoicing platform for NDIS and disability support providers: end-to-end workflows spanning invoicing, scheduling, time tracking, payroll, care intelligence, and compliance. Success means an agency can run the whole field-to-claim cycle on the phone — capture work in the field, bill it correctly under NDIS rules, and get paid — without re-keying between tools.

## Positioning

NDIS-native by construction: the NDIS price guide and billing-cap validation are built into invoice generation, so invoices are claim-safe rather than claim-checked after the fact. Combined with an unbroken field-to-claim flow (geofenced clock-in → timesheet → invoice → NDIS claim) and multi-tenant agency hosting with role-based isolation. A generic invoicing product could not truthfully copy any of these three without rebuilding NDIS domain rules.

## Operating Context

- NDIS-specific billing: support items carry billing caps (`assets/ndis_support_items.json`); invoice date ranges follow NDIS plan periods, not calendar months.
- Claims are made to the NDIA under NDIS rules; pricing data is local to the app, not fetched at runtime.
- Payments via Stripe, PayPal, Square; accounting integrations Xero, MYOB, QuickBooks; calendar sync Google Calendar and Outlook.
- Successor to a battle-tested legacy desktop invoicing system — the mobile app converts it, preserving its NDIS correctness.
- Store presence: live on Google Play (`com.bishal.invoice`); Apple App Store submission in progress.

## Capabilities and Constraints

- Multi-tenant data isolation and role-based access control (admin/owner/employee/client views).
- Invoicing with automatic numbering, credit notes, PDF generation, multiple invoice types.
- Shift scheduling, roster templates, geofenced clock in/out, timesheets with conflict detection.
- Push notifications (Firebase), offline caching (Hive), file/photo storage, real-time sync.
- NDIS cap validation is a hard constraint: invoice logic must validate against caps and must not be bypassed.
- Overtime/shift time arithmetic is historically fragile — changes there need extra care.
- Localization via ARB/intl (locale-aware money/date formatting); user-facing strings are never hardcoded.

## Brand Commitments

- Product name renders as "CareNest" (bundle id `com.bishal.invoice`).

## Evidence on Hand

- Google Play listing: https://play.google.com/store/apps/details?id=com.bishal.invoice
- Release-prep docs in-repo: `APP_STORE_READINESS.md`, `APP_STORE_SUBMISSION_CHECKLIST.md`, `APP_STORE_REVIEW_NOTES.md`
- Privacy policy: https://bishalbudhathoki.com/carenest/privacy-policy/ · Support: https://bishalbudhathoki.com/carenest/support/
- NDIS support-item data asset: `assets/ndis_support_items.json`
- Store screenshots live in-repo (`store-screenshots/`)
- Absence: no testimonials, case studies, benchmarks, or customer logos in the repo — future work must not fabricate them.

## Product Principles

1. Claim-safe by construction: NDIS pricing rules and billing caps are validated when invoices are generated, never bypassed or removed.
2. One unbroken field-to-claim flow: data captured in the field is the data that bills — no re-keying between systems.
3. Tenant isolation and role boundaries are inviolable; they are never traded for convenience.
4. The field experience leads: workers operate in real conditions (patchy networks, geofence edge cases, one-handed use).
5. Correctness over cleverness: money, shifts, and claims must reconcile exactly.

## Accessibility & Inclusion

- Open decision: no confirmed accessibility standard yet. The NDIS ecosystem makes accessibility material (participants and carers may encounter every surface); a WCAG target should be decided before the App Store submission story is finalized.
