# Test Sure locally

The local preview runs Rails, Vite, Sidekiq, PostgreSQL, and Redis through Docker Compose. Use a local database and the included sample data for the checks below.

## 1. Start the preview

Install Git and Docker with the Compose plugin. On Windows and macOS, start Docker Desktop before running the commands.

```sh
git clone https://github.com/AustilityNeura/sure-zakat-submission.git
cd sure-zakat-submission
```

On Windows, run the first command on a fresh checkout. Use the second command on later launches.

```powershell
.\bin\dev-local.ps1 -Prepare
# Later launches
.\bin\dev-local.ps1
```

On macOS or Linux, run the database setup once, then start the preview.

```sh
docker compose -f compose.dev.yml run --rm --build app bundle exec bin/rails db:prepare
docker compose -f compose.dev.yml up --build --watch
```

Open [Sure on localhost](http://localhost:5173) when Rails and Vite are ready. Keep that terminal running. Stop the preview with `Ctrl+C` to retain your local data. If port 5173 is taken, set `SURE_DEV_PORT` to a free port before launching and use that port in the browser.

## 2. Load the sample Zakat data

From a second terminal, run the command below from the repository root. Replace `choose-a-local-password` with a disposable password of eight or more characters. Run this against the local preview database.

```sh
docker compose -f compose.dev.yml exec -e ZAKAT_DEMO_PASSWORD=choose-a-local-password app bundle exec bin/rails demo_data:zakat
```

Sign in as `zakat-presentation-5fa083@example.test` using the password you chose. The sample account starts in Arabic with Zakat preview enabled. To change the language, open **Account → Preferences → Language**. If you're using your own local account, enable **Preview Features** on the Preferences page to show Zakat in the navigation.

The import prints the local URLs of the saved assessments. The fixture for **June 15, 2025** has a saved estimate of **450 JOD**, and the **April 1, 2025** fixture has a saved estimate of **0 JOD**. Reimporting into the same database keeps the password from the first import.

## 3. Check the Zakat flow in the browser

| Check | What to look for |
| --- | --- |
| Open **Zakat**, then **Calculate my Zakat** | The review opens over the dashboard and discovers accounts for the selected date. Try **June 15, 2025** to use the sample ledger and stored prices. |
| Review an asset with missing information | Use a fresh local account or add an asset with no saved Zakat purpose. The review asks for the missing fact. If asked about ownership, choose partial ownership to reveal the percentage field. |
| Inspect the **Zakat obligation breakdown** on the dashboard and in the wizard result | The button opens a window. Expand a category to see the assets, eligible wealth, and calculation reasoning. Displayed contributions should add up to the displayed estimate. Missing information should show as unresolved or provisional. The dashboard uses today's date, so use the wizard's historical date to check the sample figures. |
| Try an optional metal holding | In the result, choose **Add unregistered gold or silver** and check that the form appears on request. You can finish a review without using it. |
| Record a sample payment | Open the saved **June 15, 2025** assessment. Record a partial payment and confirm that the remaining balance drops by the payment amount. |
| Switch language and appearance | Try Arabic and English, a narrow window, and dark mode. Check that the modal and breakdown remain readable, and that Escape and clicking outside dismiss the breakdown. |

## Optional focused Rails tests

If your Rails development environment is already configured with a separate test database, run these checks from the repository root.

```sh
bin/rails test test/controllers/zakat_reviews_controller_test.rb test/controllers/zakat_payments_controller_test.rb test/models/zakat_review
```

The Docker preview image serves the app. See [development and verification](docs/llm-guides/development.md) for the Rails test and devcontainer setup.
