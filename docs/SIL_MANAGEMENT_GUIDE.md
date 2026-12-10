# SIL Management — End-to-End Guide (Provider + Client)

Full lifecycle of Supported Independent Living (SIL) in Carenest: from
property setup through quotes, signatures, rosters of care, shifts, staffing
and invoicing — including the **client-side** self-signing flow in the client
portal. Operational screenshots live in `assets/sil-guide/` (referenced below);
the shift-assignment companion doc with the same screenshots is
`SIL_SHIFT_ASSIGNMENT_GUIDE.md`.

> SIL invoicing is **registered-provider only** (every `/api/sil/*` endpoint
> fails closed with `403 SIL_REQUIRES_REGISTER_ORG` for unregistered orgs) and
> always goes through the roster-of-care path — never the standard
> client/employee invoice path.

---

## Lifecycle at a glance

```
SILProperty ── SILOccupancy (participant ↔ room, dates)
     │                  │
SILRatioRule (staff:participant per shiftType)
     │                  ▼
SILQuote ── sign (admin on-behalf OR client self-sign) ──► ServiceAgreement (active)
     │                                                            │
     ▼ convert                                                    ▼ consent gate
SILRosterOfCare (agreed supports) ──► Plan week ──► Shifts ──► SILRoster (staffed, published)
     │
     ▼ + billing period inside participant's NDIS plan
SIL invoice (claim CSV | plan-manager PDF) ──► dispatch
```

---

## Part 1 — Provider (admin) side

### 1. Prerequisites
- Organisation NDIS status = `registered` (Organisation → NDIS tab; enum
  `registered / unregistered / applying` — `applying` counts as unregistered).
- QA/dev data: `backend/scripts/seed_ndis_sil_mock.js [orgId]` writes the
  whole chain (properties, occupancy, ratio rules, quotes, RoCs, invoices);
  inspect with `verify_ndis_sil_seed.js [orgId]`.

### 2. Create the property
**SIL Management → Properties tab → New property.**
Captured: name, property type (house/townhouse/apartment/group_home/other),
**SIL design category** (basic, basic_vacancy, improved_liveability, robust,
fully_accessible, high_physical_support, …), room count, and address
(street, suburb, state, postcode).
The property detail view shows rooms, occupancy and vacancies, and can vacate
a room.

![SIL properties tab](assets/sil-guide/10-sil-dashboard-properties.png)

### 3. Place the participant (occupancy)
**Property detail → occupancy action.** Links a client (participant) to a room
with effective dates; the roster's materialisation and billing use this
linkage. Absences are recorded from the same view via the absence sheet.

### 4. Ratio rules (staffing guardrails)
Rules like "day 1:1, active night 2:1" drive the roster builder's warnings and
the publish gate. **No mobile UI yet** — maintained via API/seed
(`POST/PUT /api/sil/ratio-rules`). *(Improvement candidate, see Part 7.)*

### 5. Create and send the quote
**SIL Management → Quotes tab → New quote (FAB).**
The dialog accepts **multiple support lines** in one quote (item number,
hours/week, unit price, weekly pattern: days + start/end). Send moves the
quote `draft → sent`.
Quote tiles lead with the **client name + property**, then status and weekly
total.

### 6. Signature — two paths
- **Admin on-behalf:** quote row → Accept → signature dialog (signatory name,
  role, typed signature). Records the e-signature on the quote.
- **Client self-sign:** Part 2 below — preferred path; no admin involved.

Either way, acceptance **auto-generates/links an active ServiceAgreement**
(Milestone 6.1) and emails the signed agreement to the client (clients don't
use the provider app for agreements; mail failures never roll back
acceptance).

### 7. Convert to a roster of care
Quote row → Convert (accepted quotes only). Quote lines map 1:1 into the RoC's
`supports` (item, hours, price, gst, weekly pattern); review cadence is set
here (default quarterly). The RoC appears in the **Rosters of Care** tab with
row actions: **Activate**, **Plan week**, **Assign shifts**, **Generate
invoice**, **Amend supports**.

![RoC row actions](assets/sil-guide/01-roc-row-actions.png)

### 8. Activate (consent gate)
Activating a non-active RoC requires an **active signed ServiceAgreement**
(Milestone 4.2). Without one the server returns
`409 SERVICE_AGREEMENT_REQUIRED`; the app offers an explicit
**bypass-consent dialog** (reason recorded in RoC history) for emergency
overrides.

### 9. Amend supports
RoC row → **Amend supports**: remove existing lines, add new ones (same line
editor as quotes), with a **mandatory change note** recorded in RoC history.
The server replaces `supports` wholesale — amendments stay auditable.

### 10. Plan the week and staff the roster
RoC row → **Plan week** → pick any day of the week → the agreed weekly
pattern is materialised into unassigned `Shift` docs (idempotent) and the
**roster builder** opens: ratio warnings per shift, tap an unassigned shift →
**Assign support worker** → counts update live from the server; publish when
satisfied (ratio-breach gate enforced).

![Roster builder](assets/sil-guide/09-roster-builder-staffing.png)

### 11. Create additional shifts (Schedule Assignment)
RoC row → **Assign shifts** → pick employee → pick client → confirm dialog →
Schedule Configuration (date, start/end, break, **High Intensity** switch) →
**Select NDIS item** (picker is high-intensity-filtered when the switch is on;
server enforces `422 HIGH_INTENSITY_ITEM_REQUIRED` on mismatch) → **Add
Schedule** → repeat → **Submit Assignment** (atomic per pair; shifts land
linked to the RoC; SIL-linked assignments carry a SIL badge in the
assignment list).

![Schedule configuration](assets/sil-guide/04-schedule-config-hi.png)
![Added schedule](assets/sil-guide/12-added-schedule-card.png)
![Post-submit summary](assets/sil-guide/06-post-submit-summary.png)

### 12. Generate and dispatch the SIL invoice
RoC row → **Generate invoice** → set the **billing period** (must sit inside
the participant's NDIS plan period, else `OUTSIDE_PLAN_PERIOD`) and optional
due date. Artefacts follow funding:
- **NDIA-managed** → claim CSV (`billing.artifact = claim_csv`);
- **plan-managed** → invoice PDF addressed to the plan manager.

An idempotency key prevents double-billing a period. **Dispatch** emails the
claim/invoice to the NDIA or plan manager.

![Invoice dialog](assets/sil-guide/07-invoice-dialog.png)
![Generated invoice](assets/sil-guide/11-invoice-generated.png)

---

## Part 2 — Client side (client portal)

Clients sign in to the **client portal** with their own account (same Firebase
auth; identity is resolved server-side from the account, so a client can only
ever see their own data).

1. **Open the portal dashboard.** Sections: price-change consents, **Your SIL
   quotes**, family access, appointments, worker location, messaging,
   feedback, invoices, service history.
2. **"Your SIL quotes" section** lists every quote addressed to the client
   with its status (`draft / sent / accepted / declined`) and support lines.
3. **Sign** (quotes in `sent` / `pending_signature`): the signing sheet shows
   the line summary and collects signatory name, signing-as role
   (participant/guardian/nominee), a typed signature and a consent checkbox
   ("I agree to these supports and the service agreement terms.").
4. **Submit** → server records the e-signature on the quote, flips it to
   `accepted`, and auto-activates the ServiceAgreement (the RoC consent gate
   is satisfied without admin involvement). The card then shows
   "Signed by …".
5. The provider is **not** emailed anything new; the agreement email already
   went out at acceptance. Clients currently **cannot** view the signed
   agreement document or decline from the portal (see Part 7).

---

## Part 3 — API equivalents

| Step | Endpoint |
|---|---|
| Properties / occupancy / absences | `/api/sil/properties…`, `/api/sil/occupancy…`, `/api/sil/occupancy/:id/absences` |
| Ratio rules | `/api/sil/ratio-rules…` |
| Quotes (admin) | `/api/sil/quotes…`, `/accept`, `/decline`, `/convert` |
| Materialise week | `POST /api/sil/rosters-of-care/:rocId/materialize-shifts` |
| Staff a roster entry | `PUT /api/sil/rosters/:rosterId/staff` |
| Amend RoC supports | `PUT /api/sil/rosters-of-care/:rocId` (`supports` + `changeNote`) |
| Generate SIL invoice | `POST /api/sil/rosters-of-care/:rocId/invoice` (`from`, `to`, `X-Idempotency-Key`) |
| Dispatch | `POST /api/sil/invoices/:invoiceId/dispatch` |
| **Client: my quotes** | `GET /api/client-portal/sil-quotes` |
| **Client: self-sign** | `POST /api/client-portal/sil-quotes/:id/sign` |

All `/api/sil/*` endpoints enforce registered-org + org-membership gates;
client-portal endpoints resolve identity from the authenticated account.

---

## Part 4 — Data model pointers

- `silProperties` — name, type, `silDesignCategory`, `address`, `rooms[]`.
- `silOccupancies` — participant ↔ room with dates.
- `silRatioRules` — required staff per shiftType per property.
- `silQuotes` — `lines[]`, `totals`, `signature{signedBy, signatoryRole, signatureData, signedAt, ipAddress}`, `status`.
- `serviceAgreements` — `agreementNumber`, `status (…signed/active…)`, `signedBy{…}`, `ipAddress`; auto-linked on acceptance.
- `silRostersOfCare` — `supports[]` (weekly pattern), `reviewSchedule`, `status`, `history[]` (amendments/bypasses).
- `shifts` — `silRosterOfCareId`, `shiftType`, `employeeId`, `clientId`, `startTime/endTime`, additive `highIntensity`, `ndisItem`.
- `silRosters` — `entries[]` with `shiftId`, `requiredStaff`, `assignedStaff`, `staffUserIds`, `compliance` (derived from `Shift.employeeId`).
- `invoices` — `metadata.generationMethod = sil_roster_of_care`, `metadata.silPeriod`, `billing.artifact`.
- `clientAssignments` — `schedule[]` + additive `silContext{propertyId, rosterOfCareId}` (feeds the SIL badge).

---

## Part 5 — Gates and error codes

| Code | Meaning |
|---|---|
| `403 SIL_REQUIRES_REGISTER_ORG` | Organisation not NDIS-registered (`applying` counts as unregistered). |
| `409 SERVICE_AGREEMENT_REQUIRED` | RoC activation without an active signed agreement; bypass requires explicit reason. |
| `422 HIGH_INTENSITY_ITEM_REQUIRED` | High-intensity shift submitted with a non-high-intensity NDIS item. |
| `OUTSIDE_PLAN_PERIOD` (422) | Billing period outside the participant's NDIS plan dates. |
| `403` (client portal) | A client attempted to view/sign another client's quote. |
| `409` (quote sign) | Quote not in a signable status (`sent`/`pending_signature`). |

---

## Part 6 — Troubleshooting

- Roster counts look stale: staffing must go through
  `PUT /api/sil/rosters/:id/staff`; the builder renders from that response.
- SIL badge missing on an assignment: the list endpoint must project
  `silContext` (fixed in `f90c31b`); refresh by re-entering the list (the
  header refresh button does not re-fetch).
- Agreement email not received: check mail config — dispatch is best-effort
  and logged (`Service agreement email dispatch failed`).
- Dev App Check: debug builds use the registered debug token
  (`APP_CHECK_DEBUG_TOKEN` define).

---

## Part 7 — Known gaps / improvement candidates (review list)

1. **Client cannot view the signed agreement** (PDF/summary) in the portal —
   only the quote summary and signature confirmation.
2. **No client-side decline** of a quote from the portal (decline is admin-only).
3. **Ratio rules have no mobile UI** (API/seed only).
4. **Quote lines can't be edited after send** — amendments require a new
   quote + re-convert or RoC amend.
5. **Typed-signature only** — no canvas/hand-drawn signature capture.
6. **Magic-link signing for clients without portal accounts** — today the
   client must have a portal login; an email magic-link flow would remove
   that dependency.
7. **Agreement PDF artefact** — the agreement is a record + email summary; no
   generated PDF document for the client's records.
8. **Occupancy from the vacancy board** exists per property; a global
   participant-to-property placement view is missing.