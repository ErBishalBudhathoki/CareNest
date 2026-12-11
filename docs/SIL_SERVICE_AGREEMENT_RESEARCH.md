# Custom Service Agreements — Research & Design (SIL)

Status: **research draft for review** (no implementation yet). Companion to
`SIL_MANAGEMENT_GUIDE.md` Step 8/10 and `SIL_ASSIGNMENT_FIX_TRACKER.md`.

## 1. Why this exists

Today a ServiceAgreement is *auto-created* when a SIL quote is accepted
(client self-sign or admin on-behalf). It carries the quote's supports and the
signature block, and it satisfies the RoC-activation consent gate
(`409 SERVICE_AGREEMENT_REQUIRED`). But providers also need agreements that
are **written, not generated**: custom terms agreed with a participant before
onboarding (possibly signed externally, then recorded in-app), with **real
calculations** — hours per week, annualised amounts, public holidays,
partial weeks — rather than the quote totals alone.

## 2. Current state (what we build on)

`backend/models/ServiceAgreement.js` (collection `serviceAgreements`):
organizationId, clientId, quoteId, rosterOfCareId (refs), agreementNumber,
status (…signed/active), effectiveFrom/effectiveTo, signedAt,
`signedBy{name, role, signatureData, ipAddress}`, `financials{…}`,
`participantDetails{boardAndLodgingWeekly, …, nomineeName, relationship,
paceEndorsed}`, notes, signedPdfUrl, createdBy/updatedBy.

Flow today: quote accept → `silQuoteService.acceptQuote` auto-creates an
**active** agreement → agreement email (org Gmail account via
`orgMailService`, shared-transport fallback) → RoC activation checks the
consent gate. Client portal shows quotes but **not** agreements (guide Part D
gap 1/7).

## 3. What a compliant agreement should contain (research summary)

General NDIS service-agreement practice (verify against the current NDIS
practice standards / operational guidelines before shipping — flagged as an
open item):

1. Parties: provider (organisation, NDIS registration status), participant,
   nominee/guardian where applicable.
2. Supports: item numbers, names, hours per week, weekly patterns, unit
   prices, GST treatment, and any price overrides (remember the picker's
   `$` per-client / per-org overrides — AGENTS.md domain rule).
3. Effective period and review schedule (quarterly review is the SIL default).
4. Fees and payment: amounts, invoicing cycle, board & lodging where relevant.
5. Holiday and absence handling: which public holidays are paid/unpaid, how
   absences adjust amounts.
6. Obligations: NDIS Code of Conduct, privacy, complaints & feedback process.
7. Signatures: participant (or nominee), provider representative, dates,
   captured signature evidence (we already record signedBy + ipAddress).

## 4. Calculation engine (the core of #4)

New `backend/services/serviceAgreementCalcService.js` — pure functions, fully
unit-tested:

**Inputs**
- `lines[]`: supportNumber, hoursPerWeek, unitPrice, gstCode, weekly pattern
  (days + start/end), optional price overrides (client/org).
- `period`: { from, to } (or null → rolling 52-week basis).
- `state`: AU state/territory for public holidays.
- `holidayPolicy`: `paid` | `unpaid` | `pro-rata` (default proposal: `unpaid`,
  configurable per agreement).
- `partialWeekPolicy`: pro-rata hours for the start/end week (default).
- `financials.boardAndLodgingWeekly`.

**Outputs per line**
- `weeklyHours`, `weeklyAmount` (hours × unitPrice), `gstAmount`.
- `periodWeeks`, `holidayHoursAdjusted` (hours removed/kept per policy on
  holiday dates matching the line's weekday), `periodAmount`,
  `annualisedAmount` (weeklyAmount × 52, or actual weeks in period when a
  period is given).

**Holiday calendar**
- AU national + per-state public holidays for the agreement's state, cached
  per year (small static table in-repo or a seed script; **no runtime network
  fetch**, consistent with the NDIS pricing-data rule).
- A holiday only reduces hours when it falls on a weekday in the line's
  weekly pattern.

**Caps**
- Invoice/cap validation stays untouched (AGENTS.md: never bypass cap
  validation). The engine's amounts are *agreement* amounts; cap checks remain
  in the billing path.

## 5. Data model proposal

Extend rather than replace: keep `serviceAgreements` as the signed artefact
that the consent gate checks; add an optional `custom` block:

```
custom: {
  createdBy, createdAt,
  sections: [ { key, title, body } ],        // authored clause text
  clauseLibraryIds: [ObjectId],               // reusable org clauses
  calculation: {
    state, holidayPolicy, partialWeekPolicy,
    lines: [ …snapshot of priced lines… ],
    period: { from, to } | null,
    totals: { weeklyAmount, periodAmount, annualisedAmount, gstAmount },
  },
  source: 'external' | 'built',               // signed externally then recorded
  externalSignedPdfUrl,                       // scanned/externally signed copy
}
```

- `source: 'external'` supports the "done externally at onboarding" case:
  record the agreement, attach the signed PDF, mark active after an explicit
  confirm (history entry records who confirmed and why).
- New collections only if needed: `serviceAgreementClauses` (org clause
  library) — otherwise clauses live inline in `sections[]`.

## 6. Dashboard UX (provider side)

New surface under SIL Management (or a dedicated "Agreements" tab):

1. **List**: agreements (auto + custom) with status, client, period, totals.
2. **Builder wizard**: Parties → Supports & pricing (reuse the quote line
   editor incl. `$` overrides) → Holidays & policy (state, holiday policy,
   partial-week policy) → Clauses (library + free text) → Review (live
   calculation preview panel: weekly/period/annual totals, holiday-adjusted
   hours) → Save as draft / mark externally signed / send for signature.
3. Signature: reuse the existing signature capture (typed + role + consent)
   and the client self-sign sheet where the participant has a portal account.
4. Email: dispatch via `orgMailService` (same account as quote/agreement
   email).

## 7. Integration points

- **Consent gate unchanged**: it checks an *active signed* agreement; custom
  agreements become active through the same path (sign or explicit external
  confirm), so RoC activation keeps working.
- **Quotes**: a custom agreement can be created standalone; optionally link a
  quote (existing quoteId ref) to keep the paper trail.
- **Client portal (later phase)**: view + sign custom agreements from the
  portal closes guide Part D gaps 1 and 7.
- **Invoicing**: untouched — billing still derives from RoC shifts; the
  agreement's amounts are reference/compliance data.

## 8. Phasing

| Phase | Deliverable |
|---|---|
| P0 | This research doc approved; open questions answered |
| P1 | `serviceAgreementCalcService` + holiday calendar + unit tests (pro-rata, holiday policies, GST, annualisation) |
| P2 | Model `custom` block + codegen; API CRUD + external-sign confirm with history; backend tests |
| P3 | Builder wizard UI + live calculation preview; agreement list; l10n; widget tests |
| P4 | PDF artefact + client-portal view/sign; clause library UI |

## 9. Open questions (need your answers before P1)

1. **Holiday default**: unpaid (hours removed on public holidays) or paid?
2. **Annualisation basis**: ×52 weeks always, or actual weeks in the period?
3. **External agreements**: is "mark externally signed + attach PDF" enough to
   satisfy the consent gate, or should it require a second-person confirm?
4. Do custom agreements ever cover **multiple clients** (e.g. siblings sharing
   a home), or strictly one participant?
5. Clause library: start with a built-in starter set per state, or empty and
   let providers write their own?