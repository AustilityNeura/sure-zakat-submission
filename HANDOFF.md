# Sure Zakat handoff

## Current handoff — December 17, 2026

The active checkout is `C:/Users/UnclePC/Documents/GitHub/sure` on `main` at
`da5d67807`. The preview, README, dashboard, payment tracking, and review
workspace changes are uncommitted in this checkout. Use this same local
checkout. The user asked to conserve their remaining usage and reported 22
left. Read this section, confirm briefly, and wait for the next request.

### Start here

- Open the [Zakat dashboard](http://localhost:5173/zakat_reviews) or
  [review workspace](http://localhost:5173/zakat_reviews/new) on the running
  preview. Choose Arabic or English under **Account → Preferences → Language**.
- Dashboard work includes the searchable Hawl overlay, animated disclosures
  and status picker, Tajawal in Arabic, and a Nisab indicator. Reviewed wealth
  can establish that Nisab was met even if another balance needs review.
- Saved estimates offer **Record payment** for full or partial payments, with
  a separate payment date. User, assessment date, and currency group the
  payment history across revised estimates. The user authorized the local
  migration and `20261217120000` was applied. The demo still has no receipts.
- **Calculate my Zakat** opens a modal on the dashboard. It discovers dated
  assets, reuses private dated facts, and asks one unresolved question at a
  time. Property, vehicle, and other asset forms can save a dated Zakat
  purpose. Register physical metal under **Other Asset**, or add an
  unregistered holding from the estimate. The advanced workspace and guided
  flow remain available. Existing snapshots and payments use the same engine.
- The local data contains ten accounts/assets and three metal portions.
  The supported subtotal is **1,300 ILS**. The original bank record is
  unchanged and shows a real ownership-evidence gap. Demo data is local.
- Last verification passed **63 focused Rails tests, 576 assertions**.
  Scoped Ruby, ERB, and Biome checks passed. Arabic and English were checked
  in the browser, including issue targeting and in-place recalculation.
  Dark-mode visual verification and the full pre-PR checklist remain pending.

### Individual submission

The follow-up round asks for improvements to the existing solution. The email
emphasizes understanding the architecture, finding and fixing gaps, and
improving the product and user experience. Work in a personal GitHub fork or
copy, add a short README section explaining the changes, and reply to the
attached question with the repository link. The stated deadline is Thursday,
December 17 at 3:00 PM Palestine time. The active checkout's `origin` is
`AustilityNeura/sure`. Confirm the personal submission repository before
publishing.

The earlier walkthrough plan led to the dashboard and workspace work recorded
above. No personal submission repository has been confirmed. No changes
have been committed, pushed, or submitted from this checkout.

### Local preview

- [Localhost](http://localhost:5173) was running and returned HTTP 200 at
  handoff. The Compose project is `sure-local` in
  [compose.dev.yml](compose.dev.yml). Docker Desktop uses Linux containers,
  and Compose Watch is running in the background.
- With Docker Desktop running, use `.\bin\dev-local.ps1` from PowerShell to
  relaunch the preview. Use `-Prepare` only when explicitly preparing the local
  database. The current database is already initialized. The launcher finds
  the per-user Docker Desktop install even when the terminal has an older PATH.
  See [the development guide](docs/llm-guides/development.md#local-preview-on-windows).
- The hosting Compose file runs a prebuilt release. The local preview builds
  from this checkout and syncs edits into its Linux container, where Vite
  refreshes the page. It runs Rails, PostgreSQL, Redis, Sidekiq, and Vite under
  one Compose project and serves one browser URL.
- In self-hosted development, ordinary requests checked Redis and the shared
  layout checked Sidekiq health for super admins. The default development
  cache did not retain Sidekiq health between requests. The local preview now
  keeps short-lived health results in memory. This removes repeated work from
  warm navigation. Public deployment continues to use its existing settings.
- The December 17 restart exposed a stale Rails PID in the persistent
  temporary volume. The Compose configuration now puts
  `/workspace/tmp/pids` on a temporary mount. The existing database volume was
  retained. Rails health, the home page, and the Vite client each returned 200
  after the fix.
- Zakat is present in the running app. Its route and database table were
  verified. Preview Features was enabled for the sole local account, so
  Zakat should appear in the sidebar after signing in. Open [Zakat directly](http://localhost:5173/zakat_reviews).

### Zakat review workspace

The **Calculate my Zakat** action opens a modal from the [dashboard](http://localhost:5173/zakat_reviews). The [advanced workspace](http://localhost:5173/zakat_reviews/new) also remains available.
The local account contains ten accounts or assets, including the original
bank record and labeled demo cash, transfers, property, vehicle, trade
inventory, receivable, and debt. The latest demo assessment adds gold,
silver, and personal jewellery. The supported subtotal is 1,300 ILS.
The original bank account remains a missing-ownership example.

The guided review remains available from the workspace. The focused Rails
suite passed with 63 tests and 576 assertions. The local browser showed both
English and Arabic, and the Arabic issue editor remained open after an
in-place recalculation.

### Verification and references

- The PowerShell launcher and Compose configuration were checked, and the
  health-cache behavior was exercised in isolation with Rails cache classes.
  The full Rails suite for these changes is pending.
- A real template edit reached Vite's browser reload signal in about 0.9 seconds
  and appeared in Rails HTML in about 1.4 seconds. The test edit was reverted.
  Warm Privacy and Terms requests took 20–30 ms in a small sample. One earlier
  request stalled during the edit check. The user reported more responsive
  clicks than during the hackathon. Signed-in timings and a controlled
  before/after benchmark are pending.
- The [README submission notes](README.md#hackathon-submission-notes) already
  cover the localhost changes and observed results.
- The [Zakat rules and demo](docs/zakat.md) describe the Jordan Iftaa sources and
  the Shafi‘i approach used in Sure. The entry point is
  [ZakatReviewsController](app/controllers/zakat_reviews_controller.rb).
  [Report](app/models/zakat_review/report.rb) uses the existing ledger, balances,
  transfers, dated prices, and user confirmations to establish what qualifies.
  [Calculation](app/models/zakat_review/calculation.rb) applies the threshold
  and rate. A saved review keeps its original snapshot and shows a provisional
  result if relevant history changes. The Astra demo includes a 450 JOD
  estimate on 18,000 JOD of mature savings.
- The full beginner guide covers the rules, wizard interactions, data
  changes, and worked examples. Local download
  `C:/Users/UnclePC/.codex/visualizations/2026/12/15/01a27936-1c79-7fd3-88f4-9dfbebe9ee4a/Sure-Zakat-Guide.txt`.
- The audit found that the full-suite rule was inherited from upstream and
  applies to publishing work. The available repository evidence did not
  support the suspicion of organizer-planted agent instructions.

## Historical handoff — December 4, 2026

The Windows test runs were stopped at the user's request. At that point the
branch had not been pushed, and the user wanted a passing full Rails suite
before publishing it.

### Branch and preview

- Local branch `codex/zakat-metal-quotes` is at `a8d63f7934ea791ba7a1ff57e79835eeff110402`. Its two commits add live gold and silver buying quotes and simplify the display.
- A dry-run push to `https://github.com/AustilityNeura/sure.git` succeeded
  during that attempt. The December 4 handoff reported no real push or PR.
- The existing Windows preview was on [port 3001](http://localhost:3001/zakat_reviews/new?locale=ar). Its last verified build shows two prices with reduced display precision and puts quote and conversion details in the saved report.

### Verification

- All 18 focused Zakat tests passed with 88 assertions. Arabic at 390 px and English at 1200 px were checked in Chromium. Both showed two live prices without horizontal overflow, and a historical date opened manual entry.
- The full suite did not complete. Native Windows has fixture and test-runner differences. The three PDF upload failures reproduced on `main` and passed after the isolated runner used binary fixture uploads. The release-note workflow tests passed on `main` after reading the output as UTF-8 bytes to preserve CRLF. A PDF extraction fixture also requires checkout with `core.autocrlf=false` to preserve its byte offsets.
- The full suite was split over three temporary checkouts that together cover the same 1,319 test files as the CI file selection. The first two had no reported failures when stopped. The third reported AI configuration and encryption checks that need another run. A scoped run on `main` verified that loading `Setting` before supplying a fake OpenAI test key avoids the AI-default conflict. The encryption checks still need a real throwaway test secret in place of `SECRET_KEY_BASE_DUMMY` and a Ruby interpreter prefix for the test that starts `bin/rails` as a subprocess on Windows. Those fixes were identified but not applied.
- The Windows test adjustments were confined to temporary test copies. The committed branch contains only the Zakat feature changes.

### Previous test artifacts

The earlier handoff recorded the temporary working directory
`C:/Users/UnclePC/.codex/visualizations/2026/12/04/01a24123-670f-7763-a611-d2b403fb9169`
for the three `sure-metal-shard-*` checkouts, their logs and file lists, and
`zakat-push-test-env.ps1`. It also recorded isolated test databases and Redis
indexes for those batches.
