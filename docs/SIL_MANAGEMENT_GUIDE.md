# SIL Management — Step-by-Step Walkthrough (Provider + Client)

A click-by-click tour of Supported Independent Living (SIL) in Carenest, from
property setup through quotes, signatures, rosters of care, staffing and
invoicing — and then the **client's own side** of the same flow (signing a
quote from the client portal). Every step has a screenshot.

> **Who does what.** The *provider* (your organisation) works in the main app
> under **SIL Management**. The *client* (the NDIS participant) only ever sees
> the **client portal** — they sign quotes and view agreements there. SIL
> invoicing is **registered-provider only** and always runs through the
> roster-of-care path, never the standard invoice path.
>
> Screenshots live in `assets/sil-guide/`. The shift-assignment companion with
> the same screens is `SIL_SHIFT_ASSIGNMENT_GUIDE.md`.

---

# PART A — Provider (admin) side

## Step 1 — Open SIL Management

From the provider dashboard, scroll to **Configuration & Finance** and tap
**SIL Management**. The hub opens on the **Properties** tab with three tabs
across the top: **Properties · Quotes · Rosters of Care**.

![SIL Management hub](assets/sil-guide/00-sil-management-hub.png)

---

## Step 2 — Create the property

On the **Properties** tab, tap the **+ Property** button (bottom-right). The
**New SIL property** dialog collects everything a SIL home needs:

| Field | Notes |
|---|---|
| Name | e.g. "QATestHouse" |
| Type | house / townhouse / apartment / group_home / other |
| SIL design category | basic, basic_vacancy, improved_liveability, robust, fully_accessible, high_physical_support … |
| Number of rooms | drives the vacancy board |
| Street address / Suburb / State / Postcode | captured together (added in the Dec-2026 batch) |

![New property dialog](assets/sil-guide/20-new-property-dialog.png)

Tap **Create**. The Properties tab then lists each property with its rooms and
occupancy.

![Properties tab](assets/sil-guide/10-sil-dashboard-properties.png)

---

## Step 3 — Open a property (rooms, occupancy, vacancies)

Tap a property to open its detail. It shows the room list, who is occupying
each room, and vacancies; you can vacate a room from here.

![Property detail](assets/sil-guide/13-property-detail.png)

---

## Step 4 — Place a participant (occupancy) and record absences

From the property detail, link a client (participant) to a room with effective
dates — this linkage is what the roster materialisation and billing use. To
record a planned absence (e.g. hospital stay, holiday), open the absence sheet
and fill the start/end window.

![Absence sheet](assets/sil-guide/14-absence-sheet.png)

![Record absence dialog](assets/sil-guide/15-record-absence-dialog.png)

---

## Step 5 — Ratio rules (staffing guardrails)

Ratio rules (e.g. "day 2 staff : 1 participant") drive the roster builder's
warnings and the publish gate. Manage them in the **Ratios** tab (fourth tab of
SIL Management): each card shows the rule name, shift type, staff:participant
ratio, participant min/max, scope (properties / SIL design categories, or
"Any") and active state, with edit and deactivate actions. **+ New ratio rule**
opens the editor: name, shift type chips (day/evening/active_night/sleepover/
split), staff and participants per ratio, min/max participants, property and
design-category scope chips, and the active toggle.

![Ratio rules tab](assets/sil-guide/33-ratio-rules-tab.png)

![Ratio rule editor](assets/sil-guide/34-ratio-rule-dialog.png)

---

## Step 6 — Create a quote

Switch to the **Quotes** tab. Each tile leads with the **client name +
property**, then status and the weekly total (the identity fix from the
Dec-2026 batch). Tap the floating **+ Quote** button.

![Quotes tab](assets/sil-guide/21-quotes-tab.png)

The **New quote** dialog picks the client and funding type, then a support
line: item number, hours/week, unit price, and the weekly pattern (day chips +
start/end).

![New quote dialog](assets/sil-guide/22-create-quote-dialog.png)

A quote can carry **many support lines** — tap **+ Add support line** to stack
them into one quote (each line = one NDIS item with its own hours/pattern).

![Multi-line quote](assets/sil-guide/23-create-quote-multiline.png)

Tap **Create** to save it as `draft`.

---

## Step 7 — Send the quote

From the quote tile's menu, **Send**. The quote moves `draft → sent`, which is
the state the client can sign from. Sent quotes show a **sent** badge.

Optionally, the quote menu also offers **Email client** (sent/accepted quotes):
a confirm dialog, then the quote summary goes to the client's email through
the organisation's own Gmail account — the one configured under
**Configuration & Finance → Email Settings** (Gmail address + app password).
If no account is configured there the server answers `409
EMAIL_SETTINGS_MISSING` instead of sending from a shared account.

![Quotes sent](assets/sil-guide/24-quotes-sent.png)

---

## Step 8 — (Optional) Sign on the client's behalf

If the client has no portal account, the provider can sign for them: quote menu
→ **Accept** opens the signature dialog (signatory name, role, typed
signature). This records the e-signature. **Prefer the client self-sign path
(Part B)** whenever the client has a portal login.

![On-behalf signature dialog](assets/sil-guide/25-quote-sign-dialog.png)

Either way, acceptance **auto-generates an active ServiceAgreement** and emails
the signed agreement to the client (mail failure never rolls back acceptance).

---

## Step 9 — Convert to a roster of care

Switch to the **Rosters of Care** tab. An **accepted** quote offers **Convert**
in its row menu; the quote's lines map 1:1 into the RoC's `supports` and you set
the review cadence (default quarterly). The RoC row then exposes its actions:
**Plan week & assign staff · Assign shifts via Schedule Assignment · Generate
invoice · Amend supports**.

![Rosters of Care tab](assets/sil-guide/26-roc-tab.png)

![RoC row actions](assets/sil-guide/01-roc-row-actions.png)

---

## Step 10 — Activate (consent gate)

Activating a non-active RoC requires an **active signed ServiceAgreement**.
Without one the server returns `409 SERVICE_AGREEMENT_REQUIRED`; the app offers
an explicit **bypass-consent** dialog (a reason is recorded in RoC history) for
emergency overrides only.

---

## Step 11 — Amend supports

RoC row → **Amend supports**. The dialog lists the current lines (each with a
remove icon), lets you **+ Add support line**, and requires a **reason for the
amendment** (mandatory — it is recorded in RoC history). The server replaces
`supports` wholesale, so amendments stay auditable.

![Amend roster of care](assets/sil-guide/27-amend-dialog.png)

---

## Step 12 — Plan the week and staff the roster

RoC row → **Plan week & assign staff** → pick any day of the week. The agreed
weekly pattern is materialised into unassigned shifts (idempotent) and the
**roster builder** opens: ratio warnings per shift; tap an unassigned shift →
**assign support worker**; counts update live from the server; publish when the
ratio gate is satisfied.

![Plan week date sheet](assets/sil-guide/28-plan-week-sheet.png)

![Roster builder staffing](assets/sil-guide/09-roster-builder-staffing.png)

---

## Step 13 — Create additional shifts (Schedule Assignment)

For one-off or extra shifts outside the weekly pattern, use **Assign shifts via
Schedule Assignment**: pick the employee, confirm the client, then configure the
schedule (date, start/end, break, **High Intensity** switch) and pick the NDIS
item (the picker is high-intensity-filtered when the switch is on; the server
enforces `422 HIGH_INTENSITY_ITEM_REQUIRED` on mismatch). The picker also
offers a **$ price-override option** per item: choosing it lets you set a price
for **that specific client** and for **the organisation**, overriding the
standard NDIS price — see the note in Part C. Add each schedule, then
**Submit Assignment** — shifts land linked to the RoC and carry a SIL badge
in the assignment list.

> **$ price-override note (remember across sessions).** In *Select NDIS item*,
> the `$` option is not decorative: selecting it opens per-client **and**
> per-organisation price settings for that item. Any work on the picker,
> quotes, assignments or billing must preserve both override levels.

![Employee picker](assets/sil-guide/02-employee-picker.png)

![Client confirm](assets/sil-guide/03-client-confirm-dialog.png)

![Schedule config (high intensity)](assets/sil-guide/04-schedule-config-hi.png)

![NDIS item picker (high intensity)](assets/sil-guide/05-ndis-item-picker-hi.png)

![Added schedule card](assets/sil-guide/12-added-schedule-card.png)

![Post-submit summary](assets/sil-guide/06-post-submit-summary.png)

![Assignment list SIL badge](assets/sil-guide/08-assignment-list-sil-badge.png)

---

## Step 14 — Generate and dispatch the SIL invoice

RoC row → **Generate invoice** → set the **billing period** (must sit inside the
participant's NDIS plan period, else `OUTSIDE_PLAN_PERIOD`) and optional due
date. The artefact follows funding: **NDIA-managed → claim CSV**,
**plan-managed → invoice PDF** addressed to the plan manager. An idempotency key
prevents double-billing a period. **Dispatch** emails it to the NDIA or plan
manager.

![Invoice dialog](assets/sil-guide/07-invoice-dialog.png)

![Invoice generated](assets/sil-guide/11-invoice-generated.png)

---

# PART B — Client side (client portal)

The client signs in to the **client portal** with their own account. Identity is
resolved server-side from the authenticated account, so a client can only ever
see their own quotes and agreements.

## Step C1 — Open the client portal

After login the client lands on the **Client Dashboard** ("Manage services,
invoices, and appointments"). It stacks their sections: price-change consents,
**Your SIL quotes**, family access, appointments, worker location, messaging,
feedback, invoices, service history.

![Client dashboard](assets/sil-guide/29-client-portal-dashboard.png)

---

## Step C2 — Find "Your SIL quotes"

Scroll to the **Your SIL quotes** section. Each card shows the quote status
(`draft / sent / accepted / declined`) and its support lines. A quote in `sent`
(or `pending_signature`) shows a **Sign** button; anything already signed shows
its status without the button.

![Client SIL quotes](assets/sil-guide/30-client-sil-quotes.png)

---

## Step C3 — Open the signing sheet

Tap **Sign**. The **Sign your SIL quote** sheet shows the line summary and asks
for: **Signatory Name** (required), **Signatory Role** (participant / guardian /
nominee), a **typed signature**, and the consent checkbox *"I agree to these
supports and the service agreement terms."* The **Sign** button stays disabled
until the name and consent are provided.

![Client signing sheet](assets/sil-guide/31-client-sign-sheet.png)

---

## Step C4 — Sign

Confirm. The server records the e-signature on the quote, flips it to
**accepted**, and auto-activates the ServiceAgreement — which satisfies the RoC
consent gate with no admin involvement. The card now shows **accepted**.

![Client signed](assets/sil-guide/32-client-signed.png)

The provider is not emailed anything new; the agreement email already went out
at acceptance. Clients currently **cannot** view the signed agreement document
or decline from the portal (Part D).

---

# PART C — Reference

## API equivalents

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

## Data-model pointers

- `silProperties` — name, type, `silDesignCategory`, `address`, `rooms[]`.
- `silOccupancies` — participant ↔ room with dates.
- `silRatioRules` — required staff per shiftType per property.
- `silQuotes` — `lines[]`, `totals`, `signature{…}`, `status`.
- `serviceAgreements` — auto-linked active agreement on acceptance.
- `silRostersOfCare` — `supports[]`, `reviewSchedule`, `status`, `history[]`.
- `shifts` — `silRosterOfCareId`, `shiftType`, `employeeId`, `clientId`, additive `highIntensity`, `ndisItem`.
- `silRosters` — `entries[]` with staffing + `compliance`.
- `invoices` — `metadata.generationMethod = sil_roster_of_care`, `billing.artifact`.
- `clientAssignments` — `schedule[]` + additive `silContext{propertyId, rosterOfCareId}`.

## Gates and error codes

| Code | Meaning |
|---|---|
| `403 SIL_REQUIRES_REGISTER_ORG` | Organisation not NDIS-registered (`applying` counts as unregistered). |
| `409 SERVICE_AGREEMENT_REQUIRED` | RoC activation without an active signed agreement; bypass needs an explicit reason. |
| `422 HIGH_INTENSITY_ITEM_REQUIRED` | High-intensity shift with a non-high-intensity NDIS item. |
| `OUTSIDE_PLAN_PERIOD` (422) | Billing period outside the participant's NDIS plan dates. |
| `403` (client portal) | A client tried to view/sign another client's quote. |
| `409` (quote sign) | Quote not in a signable status (`sent`/`pending_signature`). |

## Troubleshooting

- Roster counts look stale: staffing must go through `PUT /api/sil/rosters/:id/staff`.
- SIL badge missing on an assignment: the list endpoint must project `silContext` (fixed in `f90c31b`); re-enter the list to refresh.
- Agreement email not received: dispatch is best-effort and logged (`Service agreement email dispatch failed`). The agreement email prefers the org's Email Settings Gmail account and falls back to the shared transport only when none is configured.
- "Email client" returns `EMAIL_SETTINGS_MISSING`: configure Configuration & Finance → Email Settings for the acting user (Gmail + app password); the server decrypts the stored credential server-side and never logs it.
- Client login "Account is not linked yet": the `users` record needs a `clientId` link **and** a `userorganizations` membership row (role `client`, `isActive`) — both are required for the client portal to load.

---

# PART D — Known gaps / improvement candidates (review list)

1. **Client cannot view the signed agreement** (PDF/summary) in the portal.
2. **No client-side decline** of a quote (decline is admin-only).
3. ~~Ratio rules have no mobile UI~~ — **done 2026-12-11**: Ratios tab with
   full CRUD editor (see Step 5).
4. **Quote lines can't be edited after send** (new quote or RoC amend instead).
5. **Typed-signature only** — no canvas/hand-drawn capture.
6. **No magic-link signing** for clients without portal accounts.
7. **No agreement PDF artefact** (record + email summary only).
8. **No global participant→property placement view** (vacancy board is per-property).