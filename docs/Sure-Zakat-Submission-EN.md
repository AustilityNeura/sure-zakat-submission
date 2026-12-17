# Sure Zakat — Individual Submission

**17 December 2026**

[Submission repository](https://github.com/AustilityNeura/sure-zakat-submission) · [Complete comparison with the team baseline](https://github.com/AustilityNeura/sure-zakat-submission/compare/da5d67807181a39d1c53e568942f2c2fa947beb1...890b406752971dacb3a601a0d9bfe9919419bc57)

## Overview

The individual submission builds on the team's existing Zakat solution. The main goal was to make Zakat easier to understand, calculate and track using the financial information already available in Sure.

Instead of rebuilding the calculation engine, the improvements focus on reducing unnecessary input, addressing missing information precisely, explaining the resulting obligation and supporting the user after an assessment is saved. Existing calculation rules, historical snapshots and advanced review options are retained.

## What changed, and why?

### 1. A more useful Zakat dashboard

- **Previous behavior / problem:** The existing assessment experience offered less of an at-a-glance view of the user's wealth, Zakat eligibility and payment progress.
- **New behavior:** The dashboard presents tracked wealth, the current Nisab indicator, the estimated obligation or outstanding payment balance, and a searchable Hawl tracker. Users can access the calculation flow and obligation breakdown directly.
- **Why it matters:** Users can understand their current position and identify what needs attention without opening and interpreting individual assessment records.

### 2. Smart review instead of a lengthy form

- **Previous behavior / problem:** A guided review could require users to navigate multiple inputs and sections even when financial information was already available. A full-page form can make the work feel more complicated than necessary.
- **New behavior:** “Calculate my Zakat” opens a modal over the dashboard. The workspace loads dated accounts, assets, balance and valuation records, previously saved private facts and pricing. It presents unresolved issues one at a time, allowing users to go back, revisit account details, defer issues, save a draft or confirm the estimate. For example, an ownership question offers full, partial or no ownership; the percentage field appears for partial ownership. Complete assessments can proceed directly to the result. Existing full-page and guided reviews remain accessible.
- **Why it matters:** The user reviews and confirms information instead of reconstructing their financial history. Conditional questions reduce cognitive load, while drafts and confirmation before abandoning edits protect progress.

### 3. Asset classification at the point of entry

- **Previous behavior / problem:** The purpose of a vehicle, property or other asset could need clarification during Zakat review rather than when the asset was originally recorded. A current classification is also not necessarily valid for an earlier assessment.
- **New behavior:** Property, vehicle and other asset forms can save a private Zakat purpose with an effective date. Property valuation import confirmation supports the same setting. The assessment uses the classification applicable on its selected date.
- **Why it matters:** The user can provide the relevant purpose once, update it when circumstances change, and reuse it across future reviews without losing historical context.

### 4. Registered and optional unregistered gold and silver

- **Previous behavior / problem:** Entering precious-metal holdings as a separate manual exercise can duplicate information in Sure and expose technical fields that are irrelevant to many users.
- **New behavior:** An Other Asset can contain a physical gold or silver record with weight, purity, ownership, purpose and acquisition evidence. Registered holdings are reused, and matching linked records are counted once. Precious-metal investment records are flagged for review before being treated as physical metals. Adding unregistered holdings is optional through a compact editor; disposal details are behind a disclosure.
- **Why it matters:** Users with registered holdings avoid unnecessary re-entry, users without additional metals can skip the section, and duplicate counting is prevented for matching linked entries. A name or ticker alone is not treated as evidence of ownership, weight or purity.

### 5. An explainable Zakat obligation breakdown

- **Previous behavior / problem:** A final total does not, by itself, explain which kinds of wealth contributed to the obligation or how their amounts were determined.
- **New behavior:** A shared, animated dialog is available from the dashboard and wizard result. It reads existing report totals for cash, rental income, trade/receivables, gold and silver. Each category shows its contribution and share of the total, with expandable eligible and completed-Hawl amounts, rates, wealth sources and reasoning. Display rounding is reconciled so the shown contributions add up to the shown total. Excluded assets, incomplete Hawl and unresolved records appear separately.
- **Why it matters:** Users can understand where the total came from and distinguish assessed obligations from incomplete or excluded amounts. The breakdown reuses existing report results rather than introducing another calculation engine.

### 6. Better Hawl visibility and evidence handling

- **Previous behavior / problem:** Financial history, transfers, missing evidence and historical prices can be difficult to interpret when reviewing whether an amount has completed its Hawl.
- **New behavior:** The searchable tracker presents documented spending from specific portions, transfers, values and Hijri dates using the existing Hawl logic. Targeted account and transaction editors, history-entry helpers, dated price/evidence inputs, progress and distribution views, and religious rules and sources are available. Missing evidence and unsynchronized balances remain review conditions.
- **Why it matters:** Users can understand why specific amounts are pending or eligible, then address the actual gap. The interface does not turn missing evidence into a falsely complete assessment.

### 7. Full and partial Zakat payment tracking

- **Previous behavior / problem:** A saved estimate could tell the user what they owed without a dedicated way to track individual payments and the remaining balance across revisions.
- **New behavior:** Private payment records support full and partial payments, separate payment dates and history grouped by user, assessment date and currency across estimate revisions. A new `zakat_payments` table supports the feature. The dashboard displays outstanding amounts and payment status; recording a payment leaves the original assessment snapshot unchanged.
- **Why it matters:** Users can follow their obligation through to payment, see what remains and maintain a consistent record even if an estimate is revised.

### 8. Arabic-first accessibility and shared design

- **Previous behavior / problem:** An Arabic experience needs consistent language preference, typography, right-to-left layout and usable controls across the application—not just translated words on a single screen.
- **New behavior:** Account Preferences controls Arabic across the application, and the interface uses locally hosted Tajawal with its license, RTL direction and existing plus new Arabic translations. New dashboards and dialogs reuse Sure's design-system primitives and tokens, responsive layouts, dark-mode colors, native dialogs, motion preferences and keyboard dismissal. English remains available.
- **Why it matters:** Arabic-speaking users have a more coherent experience, and the Zakat feature fits the rest of Sure rather than looking like a separate application.

### 9. A more practical local development workflow

- **Previous behavior / problem:** Windows-local setup and repeated service-health checks made development and navigation less convenient.
- **New behavior:** The Docker Compose preview separates the application, PostgreSQL and Redis services, with Rails, Vite and Sidekiq launched through a preview process file. Watched files, local preview routing, a PowerShell launcher and short-lived Redis/Sidekiq health caches support development.
- **Why it matters:** Developers can run and iterate on the solution more conveniently. Caching avoids repeated health checks during warm development navigation; no controlled performance benchmark is claimed for the final submission.

### 10. Documentation and regression coverage

- **Previous behavior / problem:** New behaviors and development setup need clear documentation and checks to make future maintenance easier.
- **New behavior:** The bilingual README, Zakat guidance, development instructions and handoff were updated. Focused regression tests were added or extended for review behavior, stored account facts, payments, localization, property flows and health checks.
- **Why it matters:** The changes are easier to understand, maintain and validate after the submission.

## Verification and submission scope

- Earlier work passed **104 focused tests with 818 assertions**, before the obligation breakdown was added.
- Earlier browser checks exercised the desktop English wizard and mobile Arabic RTL wizard in dark mode.
- No tests were run for the final obligation-breakdown change or submission push. GitHub Actions was disabled on the submission repository before pushing main. **No final test-suite or CI pass is claimed.**
- The submitted change set contains 115 files (61 added and 54 modified), including translations, documentation, fonts, application code and tests. Text changes comprise 4,162 insertions and 224 deletions; binary font files are excluded from line counts.

**Submitted commit:** `890b406752971dacb3a601a0d9bfe9919419bc57`  
**Team baseline:** `da5d67807181a39d1c53e568942f2c2fa947beb1`

## Conclusion

The work extends the existing team's implementation into a more complete Zakat experience: discover available information, resolve real gaps, explain the obligation and track its payment. It improves the user's journey while preserving the existing religious calculation methodology and historical assessment records.
