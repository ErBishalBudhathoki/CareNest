# SIL Shift Assignment & NDIS SIL Invoicing — Operator Guide

How to assign Supported Independent Living (SIL) shifts and generate the
NDIS SIL invoice in Carenest, with the gates, data model and API
equivalents. Screenshots are in `assets/sil-guide/` (relative paths below).

> Scope note: SIL invoicing is **registered-provider only** and always goes
> through the roster-of-care path — never the standard client/employee
> invoice path. Unregistered organisations are refused with
> `403 SIL_REQUIRES_REGISTER_ORG` on every SIL endpoint.

---

## 0. Prerequisites

| Requirement | Where |
|---|---|
| Organisation NDIS status = `registered` | Organisation → NDIS tab (status enum: registered / unregistered / applying) |
| Participant with an **active roster of care (RoC)** | SIL Management → Rosters of Care tab |
| RoC supports have a weekly pattern (`days` + `startTime`/`endTime`) so weeks can be materialised | RoC edit / seed data |
| Billing period inside the participant's **NDIS plan period** | `clients[].plan.startDate/endDate` |
| QA seed data (dev) | `backend/scripts/seed_ndis_sil_mock.js [orgId]`; inspect with `verify_ndis_sil_seed.js [orgId]` |

---

## Part A — Assigning SIL shifts

There are two complementary surfaces. Use **A1** to staff shifts that were
materialised from a roster of care; use **A2** to create new shifts for an
employee-client pair (including high-intensity supports).

### A1. Staff materialised shifts (roster builder)

1. Open **Command Desk → CONFIGURATION & FINANCE → SIL Management**.
2. Open the **Rosters of Care** tab and pick the participant row.
3. Tap **Plan week** (calendar icon). Pick any day of the target week; the
   agreed weekly supports are materialised into unassigned `Shift` docs for
   that week (idempotent — re-planning never duplicates) and the **roster
   builder** opens.
4. The builder shows the week, ratio warnings (`required N, assigned M`) and
   one row per shift. Tap an unassigned shift row → **Assign support worker**
   dialog → pick a staff member.
5. Counts and ratio warnings update immediately from the server response
   (staffing writes `Shift.employeeId`, the field roster entries derive
   `assignedStaff` from). Publish the roster when satisfied (ratio-breach
   behaviour is enforced per the existing gate).

![Roster builder with ratio warnings](assets/sil-guide/09-roster-builder-staffing.png)

### A2. Create shifts via Schedule Assignment

1. SIL Management → **Rosters of Care** tab → participant row → tap the
   **Assign shifts** action (middle icon on the row).
   ![RoC row actions: Plan week / Assign shifts / Generate invoice](assets/sil-guide/01-roc-row-actions.png)
2. **Pick the employee** (search or list).
   ![Employee picker](assets/sil-guide/02-employee-picker.png)
3. **Pick the client** and confirm the pairing dialog.
   ![Confirm assignment dialog](assets/sil-guide/03-client-confirm-dialog.png)
4. **Schedule Configuration**: set date, start time, end time, *Break
   Allowed*, and the **High Intensity** switch.
   ![Schedule configuration with High Intensity on](assets/sil-guide/04-schedule-config-hi.png)
5. **Select NDIS item**: with High Intensity on, the picker only offers
   high-intensity items; the server enforces the same rule (`422
   HIGH_INTENSITY_ITEM_REQUIRED` if a high-intensity shift carries a normal
   item).
   ![High-intensity filtered NDIS item picker](assets/sil-guide/05-ndis-item-picker-hi.png)
6. **Add Schedule** — a card appears in *Added Schedules*. Repeat steps 4–6
   for every shift in the pair.
   ![Added schedule card](assets/sil-guide/12-added-schedule-card.png)
7. **Submit Assignment** — all added shifts are written atomically for the
   pair; each entry is mirrored into the `Shift` store linked to the roster
   of care (`silRosterOfCareId`, `highIntensity`, `ndisItem`) and the
   `clientAssignments` doc carries `silContext` (property + RoC ids).
   ![Post-submit summary](assets/sil-guide/06-post-submit-summary.png)

SIL-linked assignments show a **SIL** badge on the assignment list
(Assignments list → SIL chip), so general and SIL pairings stay
distinguishable.

![Assignment list with SIL badge](assets/sil-guide/08-assignment-list-sil-badge.png)

---

## Part B — Generating the NDIS SIL invoice

1. SIL Management → **Rosters of Care** tab → participant row → tap the
   **Generate invoice** action (receipt icon; same row as A2's first step).
2. In the invoice dialog set the **billing period** (and optional due date).
   The period must fall **inside the participant's NDIS plan period** —
   anything else is rejected with `OUTSIDE_PLAN_PERIOD`.
   ![Invoice dialog with billing period](assets/sil-guide/07-invoice-dialog.png)
3. Confirm. The invoice is created with `metadata.generationMethod =
   sil_roster_of_care`; an idempotency key prevents double-billing the same
   period. Billing artefact follows funding:
   - **NDIA-managed** → claim CSV artefact (`billing.artifact = claim_csv`);
   - **plan-managed** → invoice PDF addressed to the plan manager
     (`billing.artifact = invoice_pdf`).
4. Optional **Dispatch** sends the claim/invoice to the NDIA or plan manager.

![Generated SIL invoice](assets/sil-guide/11-invoice-generated.png)

SIL properties and occupancy live under SIL Management → **Properties** tab.

![SIL properties tab](assets/sil-guide/10-sil-dashboard-properties.png)

---

## API equivalents

| Step | Endpoint |
|---|---|
| Materialise a week | `POST /api/sil/rosters-of-care/:rocId/materialize-shifts` |
| Staff a roster entry | `PUT /api/sil/rosters/:rosterId/staff` `{shiftId, employeeEmail}` |
| Create shifts for a pair | `POST /api/assignClientToUser` (+ optional `silContext`) |
| Generate SIL invoice | `POST /api/sil/rosters-of-care/:rocId/invoice` `{from, to, dueDate?}` (+ `X-Idempotency-Key`) |
| Dispatch | `POST /api/sil/invoices/:invoiceId/dispatch` |

All SIL endpoints enforce the registered-organisation gate (fail-closed) and
organisation membership.

---

## SIL lifecycle notes (quotes, agreements, amendments)

- **Quote identity**: Quotes-tab tiles lead with the client name and show the
  property, status and weekly total, so a list of quotes says who each was
  created for.
- **Multi-line quotes**: the create-quote dialog accepts several support
  lines (item numbers, hours, prices, weekly patterns) in ONE quote; the
  backend maps every line into the RoC's supports on convert.
- **Service agreements**: accepting a quote captures the participant's digital
  e-signature and auto-generates/links an **active ServiceAgreement**, which
  satisfies the RoC-activation consent gate. The signed agreement is emailed
  to the client (clients don't use the app); mail failures never roll back
  acceptance.
- **Amending supports**: RoC row → **Amend supports**: remove existing lines,
  add new ones, with a mandatory change note recorded in the RoC history
  (`PUT /api/sil/rosters-of-care/:id` replaces `supports` wholesale).
- **Client self-signing**: participants sign their own quotes from the client
  portal (`GET /api/client-portal/sil-quotes`,
  `POST /api/client-portal/sil-quotes/:id/sign`); identity resolves from the
  authenticated account, signing reuses the acceptance flow so the active
  ServiceAgreement lands. The admin-side signature dialog remains as the
  on-behalf fallback.
- **Property creation** captures the address (street, suburb, state, postcode)
  alongside name/type/design-category/room-count.

## Data model pointers

- `silRosters.entries[]` — `shiftId`, `requiredStaff`, `assignedStaff`,
  `staffUserIds`, `compliance` (derived from `Shift.employeeId`).
- `Shift` — `silRosterOfCareId`, `shiftType`, `employeeId`, `clientId`,
  `startTime/endTime`, plus additive `highIntensity`, `ndisItem`.
- `clientAssignments` — `schedule[]` (date/start/end/break/highIntensity/
  ndisItem) and additive `silContext {propertyId, rosterOfCareId}`.
- `invoices` — `metadata.generationMethod = sil_roster_of_care`,
  `metadata.silRosterOfCareId`, `metadata.silPeriod`, `billing.artifact`.

## Troubleshooting

- `403 SIL_REQUIRES_REGISTER_ORG` — organisation status is not
  `registered` (check the NDIS tab status enum; `applying` counts as
  unregistered).
- `OUTSIDE_PLAN_PERIOD` on invoice — billing period outside the
  participant's plan dates; move the period or extend the plan.
- `422 HIGH_INTENSITY_ITEM_REQUIRED` — high-intensity shift submitted with a
  non-high-intensity NDIS item; re-pick from the filtered picker.
- Roster counts look stale — staffing must go through
  `PUT /api/sil/rosters/:id/staff`; the builder renders counts from that
  response.
- Dev-only: backend calls require a valid App Check token; debug builds use
  the registered debug token (`APP_CHECK_DEBUG_TOKEN` define).