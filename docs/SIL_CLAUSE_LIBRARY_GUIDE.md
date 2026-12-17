# SIL Service Agreements — Clause Library & Client Signing (Step-by-Step)

A click-by-click guide to the organisation-wide **clause library** for custom
SIL service agreements, building an agreement with library clauses, sending it
for signature, and signing it from the **client portal**. Every step has a
screenshot.

> **Who does what.** The *provider* (admin/owner) manages the clause library
> and builds/sends agreements under **SIL Management → Agreements**. The
> *client* (NDIS participant) only sees the **client portal** — they read the
> clause text and sign the agreement there.
>
> Screenshots live in `assets/sil-guide/` (relative paths below). The broader
> SIL tour is `SIL_MANAGEMENT_GUIDE.md`; the calculation engine is described
> in `SIL_SERVICE_AGREEMENT_RESEARCH.md`.

---

# PART A — Provider (admin/owner) side

## Step 1 — Open SIL Management → Agreements

From the provider dashboard, scroll to **Configuration & Finance** and tap
**SIL Management**. The hub has five tabs: **Properties · Quotes · Rosters ·
Ratios · Agreements**. Tap **Agreements**.

![Agreements tab](assets/sil-guide/clause-library-01-agreements-tab.png)

The tab lists every agreement for the organisation (custom and
auto-generated) with client, agreement number, status, period and totals.

---

## Step 2 — Open the clause library

Tap **Clause library** (top-right of the Agreements tab). The dialog shows the
clauses your organisation owns, each with its title, state tag and a preview
of the clause text.

![Clause library dialog](assets/sil-guide/clause-library-02-library-dialog.png)

Clauses are **templates**. Inserting one into an agreement copies its text
into that agreement, so editing or deactivating a library clause later never
changes an agreement that is already drafted or signed.

---

## Step 3 — Import the built-in starter set

On an empty library, tap **Import starter set**. Pick the state/territory
(or **All states**) and confirm.

![Import starter set](assets/sil-guide/clause-library-03-import-starter.png)

The import is **idempotent**: clauses whose key already exists are skipped, so
running it again for the same state reports how many were created and how many
already existed. The result is shown inline under the action buttons
(e.g. `Imported 10 clauses (0 already existed).`).

The built-in starter set covers the standard sections: Parties, Supports and
fees, Public holidays, Term and review, Cancellation and short-notice changes,
Rights/obligations and Code of Conduct, Privacy and records, Feedback and
complaints, Guardianship/advocacy and Signatures, with state-specific privacy
and guardianship wording.

---

## Step 4 — Create or edit a clause

Tap **New clause** to add an organisation clause. The editor has:

| Field | Notes |
|---|---|
| Clause title | Shown as the section heading in the agreement |
| Clause text | Supports placeholders (see below); max 6 lines visible, scrolls |
| State / territory | Optional tag (`All states` or a specific state) |
| Active | Untick to save the clause as inactive |

![New clause dialog](assets/sil-guide/clause-library-04-new-clause.png)

Tap **Save**. The clause appears in the list and an inline confirmation
(`Clause saved.`) is shown in the dialog.

To change an existing clause, tap the pencil icon (**Edit clause**); the same
editor opens pre-filled. Tap **Save** to update it.

**Supported placeholders** — rendered when a clause is inserted into an
agreement (and by the backend for starter clauses):

| Placeholder | Replaced with |
|---|---|
| `{{providerName}}` | Organisation name |
| `{{participantName}}` | Selected participant's display name |
| `{{nomineeName}}` | Guardian/nominee from the wizard, or `not applicable` |
| `{{effectiveFrom}}` | Agreement start date (`YYYY-MM-DD`) |
| `{{effectiveTo}}` | Agreement end date, or `the end date` when blank |
| `{{paymentFrequency}}` | weekly / fortnightly / monthly |

---

## Step 5 — Deactivate a clause (soft delete)

Tap the block icon (**Deactivate clause**) on a clause card. The clause is
soft-deactivated: it disappears from the default list and can no longer be
inserted into new agreements, but existing agreements keep their copied text.

Toggle **Show inactive** to list deactivated clauses — they carry an
`inactive` tag.

![Show inactive](assets/sil-guide/clause-library-05-show-inactive.png)

To reactivate one, tap **Edit clause**, tick **Active** and **Save**.

---

## Step 6 — Build an agreement with a library clause

From the Agreements tab tap **New agreement**. The wizard has five steps.

### 6.1 Parties

Choose the **Participant** (one participant per agreement), optionally enter a
**Guardian / nominee** name, set **Effective from** / **Effective to**
(leave the end date blank for the 52-week baseline), **Board & lodging
(weekly)**, **Payment frequency** and **Source** (Built in app / Externally
signed).

![Wizard step 1 — Parties](assets/sil-guide/clause-library-06-wizard-step1.png)

Tap **Next**.

### 6.2 Supports & pricing

Add at least one support line: **Support item number** (e.g.
`01_801_0138_1_1`), **Hours / week**, **Unit price**, **Shift type** and the
**Weekly pattern** (Mon–Sun). Use **Add support line** for more lines.

![Wizard step 2 — Supports & pricing](assets/sil-guide/clause-library-07-wizard-step2.png)

Tap **Next**.

### 6.3 Period & holidays

Confirm the **State / territory**, start date and optional end date. Supports
scheduled on a public holiday are billed at the NDIS Public Holiday item
price (never removed or replaced).

![Wizard step 3 — Period & holidays](assets/sil-guide/clause-library-08-wizard-step3.png)

Tap **Next**.

### 6.4 Clauses

The state starter set loads into editable **Title** / **Clause text** fields
with the participant and provider placeholders already rendered.

To add an organisation clause, tap **Insert from library**, then tap the
clause in the picker.

![Insert from library](assets/sil-guide/clause-library-09-wizard-step4-insert.png)

![Insert picker](assets/sil-guide/clause-library-10-insert-dialog.png)

- The clause text is copied into the agreement (placeholders rendered) and the
  clause id is recorded as provenance.
- Clauses already present in the agreement (same title as a starter section or
  an earlier insert) are marked **Clause inserted.** and cannot be added twice.

Tap **Next**.

### 6.5 Review

The review step calculates the agreement: weekly/period/annualised totals,
52-week baseline, weeks/days/years, holiday-rated dates and per-line amounts
with GST-free (P2) status. Tap **Recalculate** after editing anything.

![Wizard step 5 — Review](assets/sil-guide/clause-library-11-wizard-step5-review.png)

Tap **Save draft**.

---

## Step 7 — Review, send for signature and share the PDF

Tap an agreement card to open its detail dialog. It shows totals, support
lines, holiday-rated dates, every clause (tap to expand the full text) and
history.

![Agreement detail](assets/sil-guide/clause-library-12-agreement-detail.png)

- **Share PDF** generates the agreement PDF and opens the system share sheet.
- **Send for signature** moves a draft to `pending_signature` and makes it
  signable in the participant's client portal.

![Pending signature](assets/sil-guide/clause-library-13-pending-signature.png)

- **Mark externally signed** attaches a signed PDF and records an external
  signature for agreements signed off-device.
- Once the agreement is signed/active it is **frozen**: the edit actions are
  gone (only Share PDF / Close remain), and the API rejects changes to
  supports, period, sections and clause ids with `409 AGREEMENT_LOCKED`.

---

# PART B — Client portal side

## Step 8 — Open Your service agreements

Sign in to the client portal as the participant. The **Client Dashboard**
shows **Your service agreements** at the top.

![Client portal](assets/sil-guide/clause-library-14-client-portal.png)

Each card shows the agreement number and status, term, weekly/period totals,
weeks/years and GST-free status.

---

## Step 9 — Read the clause text

Tap **View agreement** to expand the support lines and holiday-rated dates,
and tap any clause row (e.g. **Parties**) to expand the full clause text.

![Expanded clause text](assets/sil-guide/clause-library-15-client-expanded-clause.png)

The text is the snapshot copied into this agreement — later edits to the
organisation clause library do not change it.

---

## Step 10 — Sign the agreement

When the status is `pending_signature`, tap **Sign** on the agreement card.

![Sign dialog](assets/sil-guide/clause-library-16-client-sign-dialog.png)

Complete the dialog:

| Field | Notes |
|---|---|
| Signatory name | Required — the signer's full name |
| Signatory Role | participant / guardian / nominee |
| Type your name | Typed signature |
| Consent checkbox | Required: "I agree to these supports and the service agreement terms." |

Tap **Sign**. The agreement status becomes `signed`, the **Sign** button
disappears and the card shows the signer (`Signed by …`).

![Signed agreement](assets/sil-guide/clause-library-17-client-signed.png)

---

## Step 11 — Confirm the signed agreement (admin)

Back in **SIL Management → Agreements** the card shows `signed`. Open it to
see the frozen detail and the history trail: `created`,
`sent_for_signature` and `signed_by_participant` (with the signer's email).

![Signed agreement history](assets/sil-guide/clause-library-18-signed-history.png)

---

# Verification checklist

- [ ] Clause library opens, lists active clauses, and imports the starter set
      once per state (re-import skips existing keys).
- [ ] New clause saves and appears at the top; edit updates it; deactivate
      hides it until **Show inactive** is toggled; reactivating works.
- [ ] Insert from library copies rendered text into the wizard and records the
      clause id; already-present clauses are marked and not insertable twice.
- [ ] Saved agreement shows totals, clauses and history; **Send for signature**
      sets `pending_signature`.
- [ ] Client portal shows the agreement, expands clause text, signs, and the
      status becomes `signed` with `signed_by_participant` history.
- [ ] Signed agreement is frozen in the UI and rejects edits via the API
      (`409 AGREEMENT_LOCKED`).

---

# Known issues & fixes from the device pass (2026-12-17)

| Issue | Status |
|---|---|
| Agreements tab header sat flush against the left screen edge while cards/buttons were inset | Fixed — header now uses the same 12dp horizontal padding as the list |
| Supports step showed the Parties hint ("One participant per agreement…") | Fixed — stray hint removed |
| Review step showed the clause-library hint crammed against **Recalculate** | Fixed — review-specific hint + spacing |
| Effective/start/end date buttons shrank their labels to ~5dp via `FittedBox` | Fixed — 2-line buttons in an equal-height row |
| Nominee and typed-signature hints were ellipsized | Fixed — shortened strings |
| Insert picker allowed duplicating a clause already present as a starter section | Fixed — picker marks matching titles as **Clause inserted.** |
| Clause library save/import/deactivate feedback was a SnackBar hidden behind the modal dialog | Fixed — inline status message inside the dialog |
| A guardian/nominee typed in the wizard was not rendered in the starter "Parties" clause (the starter request didn't pass `nomineeName`, so the backend rendered `not applicable`) | Fixed — `nomineeName` is sent to the starter endpoint and the starter reloads when the nominee changes |
| Clause-library card header: state badge, edit and deactivate buttons sat flush against each other | Fixed — 8dp gaps between title, badges and icon buttons (same fix in the ratio-rule and agreement cards) |
| "Show inactive" toggle was a chip far shorter than the neighbouring buttons | Fixed — it is now a Bauhaus action button (filled when active) with the same height as its siblings |
| Tappable BauhausChips merged into a dialog-wide semantics node, so taps by label/coordinates could land on the wrong target | Fixed — chips expose their own button semantics |
| Agreement card shows `signed` in the subtitle and an `active` chip (signed implies active) | Reported only — intentional status mapping |
| Library list/picker shows raw `{{placeholders}}` because clauses are templates | By design — placeholders are rendered on insert |
| 5-tab bar made "Rosters of Care" tiny | Fixed — tab label shortened to "Rosters" |
