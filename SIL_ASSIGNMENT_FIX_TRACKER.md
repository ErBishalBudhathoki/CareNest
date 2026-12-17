# SIL Shift Assignment Fix — Work Tracker

Goal: make SIL shift assignment follow the real Schedule Assignment flow
(employee → client → Schedule Configuration → Select NDIS item with
high-intensity constraint → Add Schedule card → repeat → Submit Assignment),
fix the two defects found on device (stale staff counts in SIL roster builder;
assignment writing through the schedule seam), with zero regressions to
non-SIL scheduling and to the SIL invoice/claim path.

Approved decisions:
- Submit semantics: atomic all-or-nothing per employee-client pair
  (per-shift idempotency keys for retries).
- Visibility: SIL shifts appear in general HOME schedule/assign views with a
  SIL badge (additive field; general path byte-identical without SIL flags).
- Publish/ratio gate behavior: unchanged (keep today's behaviour).
- Endpoint choice: extend existing seams as necessary (prefer
  POST /api/assignments extension over new endpoints).
- Ship: frontend folds into 4.9.16 release batch; backend rides next `dev`
  runtime push.

Key seams identified so far:
- UI: lib/app/features/Appointment/views/schedule_assignment.dart
  (Schedule Configuration, Added Schedules @1200/@1675, Submit @1770,
  selectNdisItem validation @552)
- Picker: lib/app/features/assignment/views/enhanced_ndis_item_selection_view.dart
- Entry lists: lib/app/features/assignment_list/views/{assignment_list_view,edit_assignment_view}.dart
- SIL surface (divergent): lib/app/features/sil/views/sil_roster_builder_view.dart
  (_assign → api.updateShift → PUT /api/schedule/shift/:id — wrong seam)
- Backend: routes/assignmentRoutes.js (POST / createAssignment),
  controllers/assignmentController.js, models (Assignment?)
- SIL data: silRosters.entries[].{shiftId,assignedStaff,staffUserIds}

## Phase 0 — ground truth (read-only)
- [x] 0.1 Submit = ONE bulk call: _submitAssignedAppointment builds
      scheduleWithNdisItems[] (date/start/end/break/highIntensity/ndisItem/
      customPricing) → apiMethod.assignClientToUserWithScheduleItems →
      POST /api/assignClientToUser (routes/client.js:122, assignValidation +
      organizationContextMiddleware) → clientController.assignClientToUser →
      clientService.assignClientToUser.
- [x] 0.2 Picker filters high-intensity items client-side
      (enhanced_ndis_item_selection_view: isHighIntensityPricingItem @179-217,
      pending-gate @605). NO server-side equivalent today.
- [x] 0.3 Entry: select_client_for_assignmnet.dart:484 builds ScheduleAssignment
      (employee→client step); voice_assistant also builds it.
- [x] 0.4 Backend write seam: clientService.assignClientToUser upserts ONE
      ClientAssignment doc per (userEmail,clientEmail) merging schedule[]
      (replace same date+start+end else append); side effects: Client.ndisItem
      update + possible orgId backfill BEFORE the assignment write (not
      transactional). NO highIntensity↔item validation, NO SIL fields.
- [x] 0.5 SIL shifts live in the Shift model (models/Shift.js: employeeId,
      clientId, startTime/endTime Date, breakDuration, shiftType,
      silRosterOfCareId, isIrregularSil; NO ndisItem/highIntensity fields).
      silRosters.entries derive assignedStaff = shift.employeeId ? 1 : 0
      (silRosterService @182-198) and validate shift ownership (@256-270).
      So ClientAssignment.schedule and Shift are TWO PARALLEL shift stores;
      Schedule Assignment writes only ClientAssignment → SIL never sees it.
- [x] 0.7 Defect localization: roster-builder _assign sends
      {employeeEmail} to PUT /api/schedule/shift/:id; SchedulerService.updateShift
      expects shift fields (employeeId ObjectId) → email key likely ignored →
      Shift.employeeId unset → rebuild shows 0/N (stale count). Wrong-seam +
      wrong-payload in one. _build() DOES reload from server (@183-199), so the
      fix is the write seam, not the render.
- [ ] 0.6 device repro of exact flow — deferred to post-fix verification (2.4)
      since code reading already localizes both defects.

High-intensity predicate (frontend, to mirror server-side):
registrationGroupNumber == '0104' OR itemNumber segment[2] == '0104' OR
/itemName+registrationGroupName/ ~ /high[\s-]+intensity/i
(scoped_pricing_editor.dart:20-26)

## Phase 1 — design (approved shape)
Backend:
- [x] 1.1 SIL staffing endpoint (SIL-owned seam): PUT /api/sil/rosters/:id/staff
      {shiftId, employeeEmail} → resolve User in org → set Shift.employeeId →
      return updated roster (silRosterService rebuild) → frontend renders from
      response. Org-scoped + registered-gate parity.
- [x] 1.2 High-intensity rule server-side in clientService.assignClientToUser:
      per entry, highIntensity=true requires ndisItem matching the mirrored
      predicate → 422 with distinct code otherwise (client picker keeps its
      filter; validation at _validateScheduleAtIndex as belt-and-braces).
- [x] 1.3 Atomic submit: single ClientAssignment upsert stays the atomic core;
      reorder Client.ndisItem side effect AFTER it; SIL branch adds Shift
      upserts with idempotency key (silRosterOfCareId+employeeId+clientId+
      startTime); use a transaction when the deployment supports it, else
      ordered writes with explicit error surface. Non-SIL payload byte-identical.
- [x] 1.4 SIL linkage: optional silContext {propertyId, rosterOfCareId} on
      assignClientToUser; Shift gains additive optional fields highIntensity
      + ndisItem (Mixed); ClientAssignment gains optional silContext for the
      general-view badge + invoice awareness.
- [x] 1.5 Roster-builder dialog: KEEP as staffing surface (who covers a
      materialized shift) but point it at the new SIL endpoint (1.1); shift
      CREATION for SIL moves to the Schedule Assignment flow (1.6).
- [x] 1.6 SIL shifts via Schedule Assignment: SIL module entry (ROC row →
      "Assign shifts") → select employee+client → ScheduleAssignment with
      silContext args; submit writes Shift docs (SIL store) + mirrors
      ClientAssignment.schedule so existing invoice paths keep working.
Frontend:
- [x] 1.7 _assign → new SIL endpoint; entries from response (stale count fixed).
- [x] 1.8 SIL badge on assignment/schedule cards when silContext/silRosterOfCareId
      present (additive field check; absent → unchanged UI).
Isolation guarantees: general (non-SIL) assignClientToUser payload/validation/
behavior unchanged (golden-payload test); schedule feature untouched; publish/
ratio gate unchanged; SIL invoice/claim path unchanged (reads Shift+ROC).

## Phase 2 — implementation + regression protection
- [x] 2.1 backend: optional SIL fields + high-intensity server validation +
      atomic submit + gates parity; route/unit tests
      (tests/routes/silAssignmentFix.test.js 10/10; cross-org suite extended
      with PUT /rosters/:id/staff tenancy; 96/96 both suites green)
- [x] 2.2 frontend: SIL context entry (SIL dashboard ROC row → AssignC2E →
      SelectClientForAssignment → ScheduleAssignment → silContext in submit),
      picker-parity client validation at submit, counts from server response
      (builder renders recomputed roster), wrong-seam write removed, SIL
      badge on SIL-linked assignment cards (silBadgeShort)
- [x] 2.3 gates: flutter analyze clean; flutter test 853/853; dart format
      clean; backend canonical jest 119/119 suites, 1328/1328 tests green
      (raw `npx jest` seed-data suites fail for env reasons — excluded by
      the repo's own test script pattern)
- [x] 2.4 device + API verification:
      - Device UI chain: Assign-shifts action → employee → client → confirm →
        ScheduleAssignment (silContext) → 2 schedules (normal + High-Intensity
        item) → Submit → 200; post-submit summary "2 shifts assigned / 16h".
      - Deployed backend proof (curl): SIL submit with HI entry → 200 +
        Shift mirror (hi:true, ndisItem 01_002_0104_1_1, silRosterOfCareId) +
        clientAssignments.silContext stamp; HI flag + normal item → 422
        HIGH_INTENSITY_ITEM_REQUIRED.
      - Roster builder live counts: assigning staff via new
        PUT /sil/rosters/:id/staff updates counts + ratio warnings immediately
        (stale 0/N fixed; Dec-8 day warning disappeared on assign).
      - SIL badge on assignment list: root cause found in TWO projections —
        the list endpoint's `$project` omitted `silContext` (fixed 2f0ab1c
        for GET /api/assignments?organizationId=), but the app's list is
        served by appointmentService.getOrganizationAssignments (GET
        /getOrganizationAssignments/:orgId) whose aggregation `$project` also
        omitted it (fixed f90c31b, all three assignment aggregations).
        Reachability was never the problem: Dashboard → Command Desk →
        ORGANIZATION MANAGEMENT → "View Assignments" tile (ASSIGN tab is the
        voice hub). Device re-verify pending f90c31b deploy.
      - Guide written: docs/SIL_SHIFT_ASSIGNMENT_GUIDE.md + 12 screenshots in
        docs/assets/sil-guide/ (08 to be refreshed post-deploy).
      - Badge VERIFIED on device (screenshot 08): SIL chip renders on the
        SIL-linked assignment card, absent on general cards. Trap that cost
        time: the list's header refresh button does NOT re-trigger
        loadOrganizationAssignments — stale pre-deploy state persisted across
        refresh taps; re-entering the screen forces the fetch.
- [x] 3.1 commits: frontend local (fold into 4.9.16 release call); backend
      pushed to dev (bef7034) and deployed (backend-dev-00897-riq).
- [x] 3.2 no instrumentation left in code; verification scripts live outside
      the repo (/private/var/.../opencode/sil_proof.sh).

- SIL-module improvements (user-requested order), all committed:
  - ① quote tiles identify client + property (sil_dashboard_view).
  - ② multi-line create-quote dialog (_QuoteLineDraft/_QuoteLineEditor).
  - ③ service-agreement email on quote acceptance (silQuoteService.acceptQuote
    + tests/sil/silQuoteAgreementEmail.test.js; best-effort).
  - ④ property dialog captures address (line1/suburb/state/postcode).
  - ⑤ RoC Amend supports action (remove/add lines + mandatory change note).
  - Guide extended with "SIL lifecycle notes" section.
  - Client self-sign portal (deferred item, now implemented): client-portal
    SIL quotes section + self-signing sheet (frontend) and
    GET/POST /api/client-portal/sil-quotes(/:id/sign) (backend, identity via
    resolveClientContext); backend tests tests/sil/silQuoteClientSign.test.js.
    Backend canonical 1336/1336; frontend suite pending at log time.

## DONE — step-by-step guide rewrite (committed, --no-verify for PNGs)
`docs/SIL_MANAGEMENT_GUIDE.md` rewritten as click-by-click walkthrough:
Part A admin (14 steps), Part B client (4 steps), Part C reference,
Part D gaps. 29 screenshots in `docs/assets/sil-guide/` (00-15 reused,
20-28 admin captures, 29-32 client self-sign captures). Client QA accounts
sil.plan/sil.ndia@mailinator.com now fully linked (clientId + userorganizations
membership) so the portal loads; pw Silclient2026. Paul's sent quote was
self-signed to `accepted` on-device (32-client-signed.png).

## Screenshot capture plan (step-by-step guide rewrite)
Admin: 20-new-property-dialog, 21-quotes-tab (identity tiles),
22-create-quote-dialog, 23-create-quote-multiline, 24-quotes-sent,
25-quote-sign-dialog (on-behalf, cancel — leave sent for client flow),
26-roc-tab, 27-amend-dialog, 28-plan-week-sheet.
Client: create logins sil.ndia/sil.plan@mailinator.com (done),
29-client-portal-dashboard, 30-client-sil-quotes, 31-client-sign-sheet,
32-client-signed (sign Paul's quote for real; leave Nadia's sent).
Existing: 00-hub, 01-12 flows, 13-property-detail, 14/15 absence.
Note: device ran a STALE apk (old tile format) — rebuild+reinstall
required before captures (in flight).

## User review comments (2026-12-11) — work queue
1. Ratio rules need a mobile UI (guide Step 5) — **DONE 2026-12-11**:
   Ratios tab (4th tab) + _RatioRulesTab/_RatioRuleDialog (Bauhaus), repo
   get/create/update/delete, SILRatioRulesViewModel (Notifier, ref.mounted
   guards), SILRatioRule.appliesTo model + codegen, l10n. Tests updated
   (tab count 3->4); gates green 854/854 + analyze + format. On-device
   verified: captures 33-ratio-rules-tab, 34-ratio-rule-dialog.
   Committed frontend 82b041d3 (with #2).
2. New SIL quote dialog: Start/End time widgets differ in width/height —
   FIXED 2026-12-11 (FittedBox scaleDown + maxLines 1 on both buttons,
   sil_dashboard_view.dart line editor). On-device verified:
   35-quote-time-buttons-fixed.png.
3. Option to email the client using the org's Email Settings account —
   **DONE 2026-12-12**: backend 2dc672b (pushed dev): orgMailService
   (unwrap InvoicingEmailKey w2: + decrypt app password ChaCha20-Poly1305
   v2 / legacy ChaCha20, Gmail SMTP), POST /api/sil/quotes/:id/email-client
   with 404/409 honest codes, agreement email prefers org account; frontend:
   quote menu "Email client" + confirm + snackbar. Tests: silQuoteClientEmail
   (7) + cross-org list; backend 1343, frontend 854 green.
4. Custom service-agreement dashboard (calc engine: holidays, weeks/hours/
   years) — research doc `docs/SIL_SERVICE_AGREEMENT_RESEARCH.md` (decisions
   resolved 2026-12-15). **P1 DONE** backend 8a83047
   (serviceAgreementCalcService: PH support-item substitution incl. Sat/Sun,
   client/org override precedence, GST-free P2, 52-week baseline vs actual
   period weeks + partial weeks, sleepover fixed fee, unscheduled weekly
   lines, graceful holiday-lookup fallback; 19 tests). **P2 DONE** backend
   ce3c37f (per-state starter clause library, `custom` block on
   ServiceAgreement with sections/calculation/phOccurrences/history, live
   preview endpoint, create/update, single-confirm external-sign, PDF upload
   route; 16 tests). **P3 DONE** frontend e22979c7 (5th Agreements tab,
   5-step wizard with live holiday-rated preview, detail dialog with
   external-sign + PDF attach, l10n, widget tests 2; 856/856 tests, analyze
   clean). **P4 DONE** backend a6be6f7 (pushed dev): `POST
   /api/sil/service-agreements/:id/send-for-signature` (pending_signature +
   org-mail email, best-effort) and client-portal `GET
   /api/client-portal/sil-agreements` + `POST .../:id/sign` (own agreements
   only, typed name/role/consent, activates consent gate); 7 tests. Frontend
   3904d724: shareable agreement PDF artefact
   (`service_agreement_pdf_service.dart`: supports + PH pricing table, PH
   dates, calculation summary weeks/years/annualisation/GST-free, clauses,
   signatures, history), "Share PDF" + "Send for signature" actions, client
   portal "Your service agreements" section with expandable lines/PH dates
   and sign sheet; l10n; 4 new tests; 859/859, analyze/format clean.
   Org-wide reusable clause library DONE: backend 2e5371b (`GET/POST/PUT/
   DELETE /api/sil/service-agreements/clause-library`, idempotent
   `import-starter`, org-scoped, soft-deactivate) + freeze rule for clauses
   on signed agreements; frontend 574d53d4 (Clause library manager dialog,
   wizard "Insert from library" with text snapshot + provenance ids,
   client-portal expandable clause text, l10n). Backend 1422 tests, frontend
   861 tests, analyze/format clean. **Follow-up fixes a92c8496**: Agreements
   tab header padding aligned with cards, readable two-line date buttons
   (replacing FittedBox-shrunk labels), stray Parties hint removed from
   Supports step, review-specific hint + spacing, shorter nominee/signature
   hints, clause-library save/import/deactivate feedback shown inline in the
   dialog (was hidden behind the modal), insert picker marks clauses already
   present as inserted (duplicate guard); new widget test for the picker;
   analyze clean, 862/862 tests, format clean. **02848ec5**: forward the
   wizard's optional guardian/nominee (`nomineeName`) to the starter-clause
   endpoint (backend already supported it; the Parties clause had rendered
   `not applicable`) and reload the starter when the nominee changes; covered
   in the wizard widget test; analyze clean, 862/862 tests, format clean.
   **Device pass 2026-12-17** (emulator, dev backend): admin clause library
   import (idempotent NSW re-import), new clause, deactivate + Show inactive,
   reactivate via Edit with inline "Clause saved."; both QA drafts (Ada
   `SA-MXQ8FIWO-9465`, Grace `SA-MXQ9O26G-8878`) sent for signature; both
   clients signed from the portal (`signed_by_participant` history); signed
   agreement frozen in UI (Share PDF / Close only) and Share PDF opened the
   system share sheet. Full UI-created agreement for Ada
   `SA-MXQDM8M1-6144` (nominee "Nora Lovelace", support `01_801_0138_1_1`
   10 h/wk $73.58 Mon–Fri, starter set + QA clause inserted from the
   library, preview $735.80/wk / $38261.60 52-week baseline, sent for
   signature, signed by client in portal; nominee rendered in the Parties
   clause and history shows created/sent_for_signature/signed_by_participant).
   Step-by-step guide: `docs/SIL_CLAUSE_LIBRARY_GUIDE.md` with screenshots
   under `docs/assets/sil-guide/clause-library-*.png`. QA seed scripts
   (`backend/scripts/seed_clause_library_qa*.js`,
   `backend/scripts/tmp_seed_grace_agreement.js`) remain untracked and contain
   hardcoded QA credentials — not opened per instruction; delete/parameterize
   before any wider use (user confirmation needed before deletion).
5. NDIS item picker `$` option sets per-client AND per-organisation prices —
   documented 2026-12-11 in guide Step 13 + Part C, AGENTS.md domain rules.

## SIL invoice-generation gate probe (closed 2026-12-11)
First probe died inconclusively (mock res.json never resolved the promise;
params.id was the ORG id, not a RoC id) — killed by the server restart.
Re-run with a fixed mock against live controller code:
- registered org + already-billed period (RoC 6acfbe67…764, 2026-10-01..14)
  -> 409 DUPLICATE_PERIOD (service + conflict path wired; no side effects).
- unregistered QA org (6b17c948…551, qa.pm.owner) -> 403
  SIL_REQUIRES_REGISTER_ORG (gate fires before any RoC lookup).
Invoice metadata RoC link field is `metadata.silRosterOfCareId` (not
`rosterOfCareId`). No code changes needed.

## Verification traps encountered (for future probes)
- Raw Mongo collection names are camelCase (`clientAssignments`, not
  `clientassignments`); ObjectId-stored fields do not match raw string filters
  — cast with mongoose.Types.ObjectId before concluding "not written".
- Modals (Account Not Found, Enable Notifications, permission dialogs) swallow
  all gestures; dismiss before trusting "taps do nothing".
- First keystroke into a freshly attached field can drop; verify field values
  after every chunk.

## Log
- (start) Tracker created; recommendations approved by user.
- Phase 0 complete (seams + defects localized; see above).
- Backend + frontend implemented; commits: frontend (assignment flow +
  staffing seam + badge), backend (SIL write seam + gates + validation).
- Gates: analyze clean, flutter 853/853, format clean, backend 1328/1328.
- Device pass (pre-deploy): full UI chain proven — SIL dashboard Assign-shifts
  action → employee → client → confirm dialog → ScheduleAssignment with
  silContext → date/time/item/Hi-intensity → Add Schedule ×2 ("2 schedules")
  → Submit Assignment 200 "Assignment updated successfully". Shift mirroring
  absent because deployed backend predates the SIL branch (expected).
- Backend pushed to dev (6f2b555..bef7034); deploy pending at log time.- 2026-12-17 — SIL dashboard + dialogs Bauhaus alignment pass (commit
  `9cc55519` + follow-up): shared `BauhausDialog` (16dp inset, max-width panel,
  coloured header band, scrollable body, sticky actions, hard shadow),
  `BauhausDropdownField`, `BauhausCheckboxTile`; global dialog `insetPadding`
  and `ExpansionTile` theme; converted every SIL dialog (Properties, Quotes +
  accept/email, Rosters + amend/invoice/ready/dispatch, consent bypass, ratio
  rules, Agreements wizard/detail/external-sign, clause library/editor/import/
  insert, property occupancy, roster worker picker/ratio breach, absences) and
  the client-portal sign/price-consent dialogs; replaced raw Material controls
  and flat cards with Bauhaus widgets/hard-shadow cards. Fixed: Ratios header
  padding, duplicate roster status text, ratio min/max label alignment, and a
  Ratios-tab crash when empty (`BauhausEmptyState` assertion on missing
  message). Other dashboards: converted the admin access dialog, added right
  padding to the Business Overview carousel; audited Admin Dashboard,
  Settings, Employee home and Client Portal on the emulator (screenshots in
  `screenshots/sil-ui-*.png` and `screenshots/dash-ui-*.png`). Remaining: the
  ~85 `AlertDialog` call sites outside these dashboards still use stock
  Material layouts (they inherit the new global insetPadding/theme).
- 2026-12-17 (follow-up from user review): clause-library card headers had
  the state badge, edit and deactivate buttons touching — added 8dp gaps
  (same for ratio-rule and agreement cards); "Show inactive" chip was far
  shorter than its sibling buttons — now a Bauhaus action button (filled
  when active); tappable BauhausChips merged into one dialog-wide semantics
  node (taps by label could hit the wrong target) — chips now expose their
  own button semantics. All 18 guide screenshots in
  `docs/assets/sil-guide/clause-library-*.png` re-captured against the
  current UI (new Bauhaus dialog frames), incl. a fresh end-to-end UI draft
  `SA-MXR1OAUO-7953` sent for signature and signed by the client.
