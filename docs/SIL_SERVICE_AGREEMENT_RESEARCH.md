# Custom Service Agreements — Research & Design (SIL)

Status: **approved for build** — P1–P5 complete and device-verified
(2026-12-17; admin clause library, agreement wizard, client-portal signing).
Companion to `SIL_MANAGEMENT_GUIDE.md` Step 8/10,
`SIL_CLAUSE_LIBRARY_GUIDE.md` and `SIL_ASSIGNMENT_FIX_TRACKER.md`.

## 1. Why this exists

Today a ServiceAgreement is *auto-created* when a SIL quote is accepted
(client self-sign or admin on-behalf). It carries the quote's supports and the
signature block, and it satisfies the RoC-activation consent gate
(`409 SERVICE_AGREEMENT_REQUIRED`). But providers also need agreements that
are **written, not generated**: custom terms agreed with a participant before
onboarding — often completed externally at client onboarding and recorded
in-app — with **real calculations** — hours per week, years/weeks in the
period, public-holiday rates, partial weeks — rather than the quote totals
alone.

## 2. Current state (what we build on)

**Agreement model** — `backend/models/ServiceAgreement.js` (collection
`serviceAgreements`):
- `organizationId`, `clientId`, `propertyId`, `quoteId`, `rosterOfCareId`
  (refs); `agreementNumber` (unique per organisation);
  `agreementType`: `sil | core_supports | capacity_building | general`.
- `status`: `draft | pending_signature | signed | active | expired |
  terminated`; `effectiveFrom` (required) / `effectiveTo`.
- `signedAt`, `signedBy{name, role (participant|guardian|nominee|advocate|
  provider|''), signatureData, ipAddress}`.
- `participantContribution{boardAndLodgingWeekly, paymentFrequency
  (weekly|fortnightly|monthly, default fortnightly)}`.
- `nomineeConsent{nomineeName, relationship, paceEndorsed}`.
- `notes`, `signedPdfUrl`, `createdBy`/`updatedBy`. `toJSON` flattens
  `signedByName`, `signedByRole`, `boardAndLodgingWeekly`.
- Indexes: `{organizationId, clientId, status}`; unique
  `{organizationId, agreementNumber}`.

**Service** — `backend/services/serviceAgreementService.js`:
- `list(org,{clientId,status,agreementType})` sorted `effectiveFrom:-1`,
  `get`, `create` (auto `SA-…` number, status default `draft`, does not copy
  signature fields), `sign` (sets status `'signed'`, records signedBy/signedAt).
- `checkActiveAgreement(org, clientId, date)` requires status in
  `['signed','active']` and `effectiveFrom <= date <= effectiveTo ?? null`;
  returns `{hasActiveAgreement, agreement, reason?}` with draft/expired reasons.

**Quote-accept flow** — `backend/services/silQuoteService.js`:
- `acceptQuote` creates an **active** agreement directly via
  `ServiceAgreement.create` (`SA-SIL-…`, signedAt/signedBy, default
  participantContribution, notes) — not via `serviceAgreementService.create`.
- `_priceLines`: `billableUnits` = `days.length` (or `max(1, round(hours/8))`)
  for sleepover, else `hoursPerWeek`; `amount = round2(billableUnits ×
  unitPrice)`; price validated fail-closed (`503 PRICE_CATALOG_UNAVAILABLE`);
  line stores `supportNumber`, `supportName`, `shiftType`
  (day|evening|active_night|sleepover|split), `hoursPerWeek`, `unitPrice`,
  `gstCode` (default `P2`), `amount`, `days`, `startTime`/`endTime`,
  `priceValidation`.
- `_totals`: weeklyHours excludes sleepovers; `weeklyAmount = Σ amount`;
  `annualAmount = weeklyAmount × 52` (placeholder 52-week basis — the custom
  engine must follow actual weeks in the period).
- `_assertNdiaManagedCaps`: blocks `ndia_managed`/`combination` quotes with
  failing lines (`409 PRICE_CAP_EXCEEDED`).
- Agreement email prefers the organisation's Email Settings account
  (`orgMailService`), shared-transport fallback. Client portal shows quotes
  but **not** agreements (guide Part D gap 1/7).

**Pricing / NDIS catalogue**
- `SupportItem` (`support_items`): `supportItemNumber`, `supportItemName`,
  `price`, `priceCaps{national,remote,veryRemote,…}`, `unit`, `isLegacy`,
  effective-dated `startDate`/`endDate`, `isActive`, synced from the NDIS
  catalogue (National/Remote/Very Remote columns). Frontend's bundled
  `assets/ndis_support_items.json` mirrors the same items but is **not**
  available to the backend.
- `CustomPricing` (`custom_pricing`, managed by `services/pricingService.js`):
  client-specific (`clientSpecific:true`) beats organisation-level
  (`clientSpecific:false`) beats NDIS default; `pricingType: fixed|multiplier`,
  `customPrice`, `multiplier`, `region`, `approvalStatus:'approved'`,
  effective-dated. `priceValidationService.validatePrice/getPriceCap` enforces
  regional `priceCaps`.
- **NDIS Public Holiday items** exist as their own support items sharing the
  base name prefix with a weekday/Sat/Sun peer (e.g. Standard SIL:
  `01_801_0138_1_1` Weekday Daytime $73.58, `01_804_0138_1_1` Saturday
  $103.54, `01_805_0138_1_1` Sunday $133.50, `01_806_0138_1_1` Public Holiday
  $163.46 ≈ 2.22× weekday; High Intensity: `01_811`–`01_815` weekday/Sat/Sun,
  `01_816_0138_1_1` Public Holiday $176.84; regional National/Remote/Very
  Remote prices live in `priceCaps`). All 36 PH items in the bundle have at
  least one banded sibling. Sleepover (`01_832_0138_1_1`, unit `E`, $311.79)
  and weekly (`01_821_0138_1_1`, unit `WK`, blank price) have **no** PH
  sibling.

**Public holidays** — `backend/services/holidayService.js`:
- `getHolidayDateKeys(orgId,{startDate,endDate})` → `Set<YYYY-MM-DD>`;
  `getAllHolidays` unions organisation `holidaysList` (MongoDB) with
  Nager.Date AU (`.../publicholidays/${year}/AU`, 2.5s timeout, 6h in-process
  cache) filtered by the organisation's state
  (`organizations.address.state`, `AU-` stripped). Stored org holidays win on
  a shared date; `includeExternal:false` returns stored only; aspect caps 4
  years. Frontend `NDISMatcher._isHoliday` uses the same merged dynamic list
  (no hardcoded dates).

**Employee pay** — `backend/config/schadsRates.js` + `schadsService.js`:
- SCHADS `MA000100` multipliers (`2025-07-01`, `2026-12-01`): base 1.0,
  afternoon 1.125, night 1.15, Saturday 1.5, Sunday 2.0, **publicHoliday
  2.5**, overtime 1.5/2.0, **casualLoading 0.25 additive** (so casual PH =
  2.75× base). `classifySegment` detects PH; `resolveShiftCategory` applies
  the finish-time rule.

## 3. What a compliant agreement should contain

General NDIS service-agreement practice (verify against the current NDIS
Practice Standards / operational guidelines before shipping — kept as a
compliance review task, not a blocker for P1):

1. **Parties**: provider (organisation, NDIS registration status) and
   **exactly one participant**; an optional guardian/nominee (single person)
   where applicable. No multi-client agreements (resolved 2026-12-15).
2. **Supports**: item numbers, names, hours per week, weekly pattern,
   unit prices, **GST treatment** (NDIS supports are GST-free; line `gstCode`
   defaults `P2`), and any price overrides — preserve the picker's `$`
   per-client AND per-organisation override (AGENTS.md domain rule).
3. **Effective period** and review schedule (quarterly SIL default; years /
   weeks / hours of the agreement stated explicitly).
4. **Fees and payment**: weekly/period/annual amounts, invoicing cycle,
   `participantContribution.boardAndLodgingWeekly` and payment frequency.
5. **Public holidays**: service is **not** cancelled, removed or replaced. A
   scheduled service falling on a public holiday (weekday **or** Sat/Sun) is
   billed at the NDIS Public Holiday support-item price for that support
   (subject to the same client/org override and cap rules). Employee pay
   follows SCHADS Award public-holiday rates. See §4.
6. **Obligations**: NDIS Code of Conduct, privacy, complaints & feedback
   process — from the **built-in clause starter set per state** (starter set
   is editable per agreement).
7. **Signatures**: participant (or guardian/nominee), provider representative,
   dates, captured evidence (`signedBy`, `ipAddress`). For externally signed
   agreements: "mark externally signed + attach PDF" is sufficient to
   activate (no second-person confirm — resolved 2026-12-15).

## 4. Calculation engine (the core of #4)

New `backend/services/serviceAgreementCalcService.js` — pure, deterministic
functions, fully unit-tested, with injectable holiday/price lookups (no DB or
network inside the pure calc).

### 4.1 Holiday-rate billing model (decided)

Public holidays are **billing-rate substitutions, not absence days**:

- A scheduled occurrence on a public holiday is **never** removed, unpaid or
  cancelled. Instead of its weekday/Saturday/Sunday rate, it is priced at the
  **NDIS Public Holiday support item** for the same support (e.g. standard SIL
  `01_806_0138_1_1` $163.46, HI SIL `01_816_0138_1_1` $176.84; regional prices
  via `priceCaps`).
- The PH applies on **any** holiday date, including when the holiday falls on
  a Saturday or Sunday (no weekday-only restriction). The holiday calendar is
  the merged Nager.Date AU + org `holidaysList` set, by the organisation's
  state, from `HolidayService.getHolidayDateKeys`.
- **Never derive the PH price from a multiplier.** The user's illustrative
  "weekday $50 × 2.7" is not authoritative: the NDIS PH item price governs
  (standard ~2.22× weekday; SCHADS pay 2.5× permanent / 2.75× casual is the
  employee-pay side, not client billing).
- **Client/org `$` overrides still apply** (resolved 2026-12-15). Resolution
  order for a PH occurrence: approved client-specific `CustomPricing` for the
  PH support item → organisation-level override for the PH item → override
  carried on the scheduled base support item → PH item catalog price
  (`SupportItem.price` / regional cap). Final price is still subject to
  `priceValidationService` cap validation; ndia-managed cap rules are never
  bypassed.
- **Sleepovers**: `01_832_0138_1_1` has no PH sibling; sleepovers are a fixed
  fee per shift, so the PH date does **not** substitute a different item — the
  normal sleepover fee applies. If a PH sleepover item is added to the
  catalogue later, the engine's lookup resolves it by name prefix
  automatically. SCHADS still pays the employee the PH rate.
- **Weekly-priced items** (`WK`, price blank) are not re-rated by PH; their
  price is whatever override/price is configured.

### 4.2 Engine inputs

- `lines[]`: `supportNumber`, `supportName`, `shiftType`
  (day|evening|active_night|sleepover|split), `hoursPerWeek`,
  `unitPrice`, `phUnitPrice` (resolved PH item price, optional in pure calc),
  `phSupportNumber`, `gstCode` (default `P2`), weekly pattern `days` +
  `startTime`/`endTime`; optional client/org override metadata.
- `period`: `{ from, to }` or `null` (rolling 52-week baseline).
- `state`: AU state/territory (for holiday lookup, supplied as a holiday date
  set from `HolidayService`).
- `holidays`: `Set<'YYYY-MM-DD'>` (injected; empty = no holidays).
- `participantContribution.boardAndLodgingWeekly`, `paymentFrequency`.
- `partialWeekPolicy`: pro-rata scheduled days actually inside the period
  (default and only policy).

### 4.3 Calculations

**Per line**
- Scheduled dates in the period: every calendar date in `[from, to]` (inclusive)
  whose weekday is in `days`. A line with **no `days`** is a weekly recurring
  amount (e.g. the `WK` weekly item): it is prorated by the actual period weeks
  (`weeklyAmount × periodWeeks`) and is **not** holiday-rated (flagged
  `unscheduled: true` in the snapshot; `phOccurrences = 0`). Each scheduled
  occurrence is `base` or `publicHoliday` (date ∈ holidays).
- `weeklyHours`: sum of `hoursPerWeek` for non-sleepover lines (sleepover
  weekly hours reported separately / excluded as in `_totals`).
- **Period amount**: iterate the actual scheduled dates in the period —
  `Σ unitPrice × hours (or sleepover shifts)` for base occurrences plus
  `Σ phUnitPrice × hours (or shifts)` for PH occurrences. This automatically
  follows actual weeks in the period and handles partial start/end weeks
  without a special case.
- **Weeks**: `periodWeeks = inclusiveDays(from, to) / 7` (rounded for display,
  exact for math); `periodDays = inclusiveDays`.
- **Annualisation** (resolved): **52-week baseline** (`weeklyAmount × 52`) is
  shown as the standard projection, but when a period is given the agreement's
  period calculation follows the **actual weeks in the period** —
  `annualisedFromPeriod = periodAmount / periodWeeks × 52` and the period
  total is the actual-dates sum above. With no period: `periodWeeks = 52`,
  `annualisedAmount = weeklyAmount × 52`, `periodAmount = annualisedAmount`.
- `years` in period = `periodDays / 365.25` (display helper, not billing).
- **GST**: NDIS supports are GST-free (`gstCode: 'P2'`); `gstAmount = 0`;
  line `gstCode` preserved for claims. No tax added to totals.
- **Board & lodging**: `participantContribution.boardAndLodgingWeekly` is a
  participant contribution shown alongside totals (not added to provider
  support billing), prorated as `boardAndLodgingWeekly × periodWeeks` for the
  period (weekly figure in `totals.boardAndLodgingWeekly`, period figure in
  `totals.boardAndLodgingPeriod`).

**Holiday calendar**
- Reuse `HolidayService` (Nager.Date AU + org `holidaysList`, state-filtered,
  6h cached, 2.5s timeout, graceful `[]` fallback, max 4 years). This
  reconciles the earlier "no runtime network fetch" note: the existing app
  already does a cached fetch for SCHADS payroll and the NDIS matcher, so the
  agreement engine uses the same source. Pure calc tests inject the date set;
  an async wrapper may resolve it via `HolidayService.getHolidayDateKeys`.
- Org's own stored holidays always win on shared dates (existing behaviour).
- Holiday days that fall on a weekend still trigger PH pricing when the line
  is scheduled that day (no weekday-only rule).

**Caps**
- Agreement amounts are reference/compliance data; invoice/cap validation
  stays untouched in the billing path (AGENTS.md: never bypass cap
  validation). The engine may surface `priceValidation` metadata per line.

## 5. Data model proposal

Extend rather than replace: keep `serviceAgreements` as the signed artefact
the consent gate checks; add an optional `custom` block:

```
custom: {
  createdBy, createdAt,
  sections: [ { key, title, body } ],        // authored clause text
  clauseLibraryIds: [ObjectId],               // reusable org clauses
  calculation: {
    state,
    partialWeekPolicy: 'prorata',
    lines: [ …snapshot: supportNumber, supportName, phSupportNumber,
             shiftType, hoursPerWeek, unitPrice, phUnitPrice, gstCode,
             days, startTime, endTime, overrideSource… ],
    holidays: [ 'YYYY-MM-DD', … ],
    period: { from, to } | null,
    totals: { weeklyHours, weeklyAmount, periodDays, periodWeeks,
              years, periodAmount, annualisedAmount, gstAmount,
              boardAndLodgingPeriod },
    phOccurrences: [ { date, supportNumber, phSupportNumber,
                       baseUnitPrice, phUnitPrice, hours } ],
  },
  source: 'external' | 'built',               // signed externally then recorded
  externalSignedPdfUrl,                       // scanned/externally signed copy
  externalSignedConfirmedAt, externalSignedConfirmedBy,
  history: [ { at, by, action, note } ],
}
```

- `source: 'external'`: record the agreement, attach the signed PDF, and
  **one** explicit confirm ("mark externally signed") sets status to `signed`
  (or `active`) and is enough for the consent gate; history records who/when.
- Clause library: **built-in starter set per state** (resolved) + an
  **organisation-owned reusable library** (`serviceAgreementClauses`). The
  starter set can be imported into the org library (`POST
  /api/sil/service-agreements/clause-library/import-starter`, idempotent by
  key), and admins can create/edit/deactivate org clauses. Inserting a clause
  into an agreement **copies** its title/body into `custom.sections[]` and
  records its id in `custom.clauseLibraryIds` as provenance, so library edits
  never change a drafted/signed agreement. Signed/active agreements are
  frozen for supports, calculation, clauses and provenance (409
  `AGREEMENT_LOCKED`).
- Keep `participantContribution`, `nomineeConsent`, `signedBy` untouched;
  parties are one participant + optional guardian/nominee.

## 6. Dashboard UX (provider side)

New surface under SIL Management (or a dedicated "Agreements" tab):

1. **List**: agreements (auto + custom) with status, client, period, totals.
2. **Builder wizard**: Parties (single participant + optional guardian) →
   Supports & pricing (reuse the quote line editor incl. `$` overrides) →
   Period & holidays (state, holiday calendar preview showing which dates are
   PH, actual weeks/years) → Clauses (state starter set + free text) →
   Review (live calculation preview: weekly/period/annual totals,
   holiday-rated occurrences, actual weeks) → Save draft / mark externally
   signed (attach PDF) / send for signature.
3. Signature: reuse existing signature capture (typed + role + consent) and
   the client self-sign sheet where the participant has a portal account.
4. Email: dispatch via `orgMailService` (same org account as quote/agreement
   email).

## 7. Integration points

- **Consent gate unchanged**: it checks a signed/active agreement; custom
  agreements become active via sign or the single external-signed confirm, so
  RoC activation keeps working.
- **Quotes**: a custom agreement can be created standalone; optionally link a
  quote (existing `quoteId`) to keep the paper trail.
- **Client portal (later phase)**: view + sign custom agreements from the
  portal closes guide Part D gaps 1 and 7.
- **Invoicing**: untouched — billing still derives from RoC shifts; the
  agreement's amounts are reference/compliance data. Invoice XML keeps
  GST-free `gstCode: 'P2'`.

## 8. Phasing

| Phase | Deliverable |
|---|---|
| P0 | Research doc approved; answers received 2026-12-15 (this doc) |
| P1 ✅ | `serviceAgreementCalcService` (`backend/services/serviceAgreementCalcService.js`) + `HolidayService` resolution wrapper + 19 unit tests. Commit backend `8a83047`. |
| P2 ✅ | `ServiceAgreement.custom` block; `config/serviceAgreementClauses.js` (NSW/VIC/QLD/WA/SA/TAS/ACT/NT starter sets); `GET /api/sil/service-agreements/clauses`, `POST /api/sil/service-agreements/preview`, `POST /api/sil/service-agreements/upload-pdf`, `PUT /api/sil/service-agreements/:id`, `POST /api/sil/service-agreements/:id/external-sign`; 16 tests. Commit backend `ce3c37f`. |
| P3 ✅ | Agreements tab (5th tab) + 5-step builder wizard with live holiday-rated preview; detail dialog with sections, history, single-confirm external-sign + signed PDF upload; l10n; 2 widget tests. Commit frontend `e22979c7`. |
| P4 ✅ | Shareable PDF artefact (`service_agreement_pdf_service.dart`, frontend `3904d724`); `POST /api/sil/service-agreements/:id/send-for-signature`; client-portal `GET /api/client-portal/sil-agreements` + `POST /api/client-portal/sil-agreements/:id/sign` (backend `a6be6f7`); client portal "Your service agreements" section with view + sign; clause starter set editable in wizard. Optional org-wide reusable clause collection deferred here (delivered in P5). |
| P5 ✅ | Org-owned reusable clause library (`serviceAgreementClauses`, backend `2e5371b`): `GET/POST/PUT/DELETE /api/sil/service-agreements/clause-library`, idempotent `import-starter`, soft-deactivate, `409 AGREEMENT_LOCKED` freeze rule for signed agreements. Frontend `574d53d4` + follow-up fixes `a92c8496`, `02848ec5`: library manager dialog, wizard "Insert from library" (text snapshot + provenance ids, duplicate-title guard, placeholder rendering), client-portal expandable clause text, nominee field forwarded to the starter endpoint, readable date buttons, 5-tab label "Rosters". Device-verified 2026-12-17 (admin + 2 clients; three agreements incl. one full UI-built draft signed from portal); step-by-step guide `SIL_CLAUSE_LIBRARY_GUIDE.md`. |

## 9. Decisions log (resolved 2026-12-15)

1. **Holidays**: paid at the NDIS Public Holiday line-item price; never
   cancelled/removed/replaced. Any holiday date (weekday or weekend) triggers
   PH rating; client/org overrides still apply; SCHADS PH rate for employee pay
   (2.5× perm base, casual +0.25 loading). PH price derived from the PH support
   item, not a multiplier.
2. **Annualisation**: 52-week baseline, but actual weeks in the period are
   always followed; partial weeks pro-rated by scheduled dates.
3. **Externally signed**: mark externally signed + attach PDF is enough to
   activate; no second-person confirm.
4. **Parties**: one participant + optional guardian/nominee; no multi-client.
5. **Clause library**: built-in starter set per state, editable.

**Open implementation assumptions (document + confirm in P1 review if
needed):**
- Client/org override fallback from PH item to the scheduled base item when no
  PH-specific override exists (ensures a custom `$` price is not lost on a
  holiday).
- Sleepover has no PH item today → normal fixed fee on PH; if a PH sleepover
  item appears, prefix lookup picks it up.
- PH lookup by support-item name prefix (`"<base> - Public Holiday"`) among
  active effective-dated `SupportItem` rows; if no PH item exists, fall back
  to the base rate and flag `phFallback: true` in the snapshot.
