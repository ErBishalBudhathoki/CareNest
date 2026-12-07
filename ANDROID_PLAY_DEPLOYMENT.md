# Android Google Play Deployment — Runbook & Reference

**Repo**: https://github.com/ErBishalBudhathoki/CareNest
**Workflows**: `.github/workflows/flutter_ci_optimized.yml` (CI + internal auto-deploy),
`.github/workflows/promote-to-production.yml` (production promotion)
**Last updated**: Dec 7, 2026 — rewritten. The Aug 2026 version described a
dispatch-only deploy model, `github.run_number` versioning, and direct
production dispatches; all three were replaced (see AGENTS.md → CI/CD section).

---

## 1. Current flow

```
push to main (paths: lib/, android/, ios/, test/, integration_test/, pubspec.yaml, workflow)
   └─> security-scan ─> test ─> build-android [debug APK + release AAB]
                                        └─> deploy-android   (push to main ONLY — dispatch never deploys)
                                              ├─ resolve version from pubspec.yaml
                                              ├─ fastlane android verify_version_code  (must beat every live track)
                                              ├─ fastlane android upload_internal_aab (internal track + release notes)
                                              └─ deploy summary

manual: Actions ─> "Promote Internal to Production" ─> workflow_dispatch
   inputs: version_code (must be on internal) + confirmation = PROMOTE
   └─> fastlane android promote_internal_to_production
       (no rebuild; promotes the exact code; ships listing metadata + screenshots + icon)
```

### Hard rules

1. **versionCode** (from `pubspec.yaml`) must be *strictly higher than every
   live Play track* — enforced by the deploy job and the `verify_version_code`
   lane. Bump it on every deploy-intended push or the run goes red at the guard.
2. **Release notes are mandatory**: `android/release_notes_<versionName>.txt`,
   non-empty, **≤ 500 characters** (Play en-US cap). Keyed by version *name* —
   bumping only the code silently reuses the previous name's notes.
3. **Internal builds always target the dev backend** while production is
   offline: CI injects `DEVELOPMENT_URL` as *both* `PRODUCTION_URL` and
   `DEVELOPMENT_URL`, plus `ANDROID_MONTHLY_SUBSCRIPTION_ID=carenest_monthly`
   and `ENABLE_DEV_SUBSCRIPTION_RESET=true` (mirrors
   `android/deploy_internal_minor.sh`).
4. **Production is promotion-only** — nothing in the CI workflow can reach the
   production track. Promotion runs on the `production` GitHub environment
   (configure required reviewers there for two-person approval).
5. Docs-only pushes (root `*.md`) don't match the path filter — no pipeline,
   no deploy, no version bump needed.

---

## 2. Cutting an internal release

```bash
# 1. Bump version in pubspec.yaml  (name usually bumps with the code so fresh notes apply)
#      version: 4.9.11+233
# 2. Write tester notes (<= 500 chars)
$EDITOR android/release_notes_4.9.11.txt
# 3. Commit + push, then watch the run
git add pubspec.yaml android/release_notes_4.9.11.txt
git commit -m "release: 4.9.11+233 internal"
git push origin main
gh run list --repo ErBishalBudhathoki/CareNest --branch main --limit 1
gh run view <id> --repo ErBishalBudhathoki/CareNest --log-failed   # if red
# 4. After green: install from the internal track, verify, then promote:
#    Actions -> "Promote Internal to Production" -> version_code + PROMOTE
```

---

## 3. GitHub Actions secrets (frontend repo)

| Secret | Purpose |
|---|---|
| `ENV_FILE` | base64 of the real `.env`. Release builds **refuse** the `.env.example` fallback. Supplies `PRODUCTION_URL` / `DEVELOPMENT_URL` / `UNIVERSAL_LINK_HOST` defines |
| `GOOGLE_SERVICES_JSON` / `GOOGLE_SERVICES_JSON_DEV` | prod / dev `google-services.json` |
| `ANDROID_KEYSTORE_BASE64` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD` | release signing (a missing keystore secret makes the build step *skip* with a warning — don't rely on that) |
| `GOOGLE_PLAY_API_KEY` | Fastlane service-account JSON (internal deploy + promotion) |
| `SLACK_WEBHOOK_URL` | failure notifications |

No repository variables are currently in use.

---

## 4. Fastlane lanes (`cd android`)

| Lane | Use |
|---|---|
| `verify_version_code` | CI guard: code must beat every live track (needs `VERSION_CODE` env) |
| `upload_internal_aab` | CI internal upload (AAB must exist; enforces release notes via `ensure_changelog`) |
| `verify_store_metadata` | promotion pre-check: listing + screenshot aspect ratios (≤ 2:1) |
| `promote_internal_to_production` | the **only** production path (needs `VERSION_CODE`; refuses codes not on internal or already on production) |
| `increment_version_code` | local pubspec bump helper |
| `capture_store_screenshots` | store screenshot capture |
| `deploy_internal` / `deploy_development` | legacy local build+upload; `deploy_development` is misnamed (builds the production entry) |
| `upload_production_aab` / `deploy_production` | **gated off** by `assert_no_direct_production!` (escape hatch: `ALLOW_DIRECT_PRODUCTION=true` — do not use) |

---

## 5. Local paths

- **`android/deploy_internal_minor.sh`** — the local build+upload path (still
  policy-correct): loads `.env`, bumps the version with rollback-on-failure,
  strips dev-only plugins (`strip_dev_plugins.py`), injects the dev-backend
  defines, uploads via `upload_internal_aab`.
- **`android/deploy_with_notes.sh`** — **stale, do not use**: builds without
  URL defines (the app crashes at startup with "base URL is empty") and its
  production path is gated off.
- Store listing assets: `android/fastlane/metadata/android/en-US/` — icon,
  8 phone screenshots, title/short/full description, per-code changelogs.
  Promotion re-uploads them together with the release.

---

## 6. Gotchas

- **`FLUTTER_APP_FLAVOR` is reserved** by the Flutter framework: `--flavor`
  injects the define automatically and passing it via `--dart-define` is a hard
  `toolExit`. Never add it to build commands.
- **Pre-commit hook + binary files**: `scripts/check_sensitive_files.sh` fails
  on commits that add/modify binaries (`sed: illegal byte sequence` under
  `set -e`). Known, unfixed — use `--no-verify` with a note in the commit
  message when unavoidable.
- A red deploy-guard run after a push without a version bump is **expected
  noise**, not a regression — nothing deploys.
- Play CDN/device caches can delay icon/screenshot display by hours after an
  upload.
- `dart pub audit` does not exist in Dart 3.11 — the removed CI step was a
  permanent false warning. Dependency coverage = Trivy + Dependabot.
- Promotion resolves the AAB's versionName from the **commit that set that
  versionCode** (not the current checkout), so changelog/metadata can't drift
  from the binary.
