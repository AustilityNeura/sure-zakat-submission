[![Ask DeepWiki](https://img.shields.io/badge/Ask-DeepWiki-blue)](https://deepwiki.com/we-promise/sure)
[![View performance data on Skylight](https://badges.skylight.io/typical/s6PEZSKwcklL.svg)](https://oss.skylight.io/app/applications/s6PEZSKwcklL)
[![Dosu](https://raw.githubusercontent.com/dosu-ai/assets/main/dosu-badge.svg)](https://app.dosu.dev/a72bdcfd-15f5-4edc-bd85-ea0daa6c3adc/ask)
[![Pipelock Security Scan](https://github.com/we-promise/sure/actions/workflows/pipelock.yml/badge.svg)](https://github.com/we-promise/sure/actions/workflows/pipelock.yml)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/we-promise/sure/main/docs/screenshots/dashboard-dark.webp">
  <img alt="The Sure dashboard in two columns (cashflow, net worth, spending and outflows) beside the AI assistant answering a question about savings" src="https://raw.githubusercontent.com/we-promise/sure/main/docs/screenshots/dashboard-light.webp">
</picture>

<p align="center">
  <!-- Keep these links. Translations will automatically update with the README. -->
  <a href="https://readme-i18n.com/de/we-promise/sure">Deutsch</a> | 
  <a href="https://readme-i18n.com/es/we-promise/sure">Español</a> | 
  <a href="https://readme-i18n.com/fr/we-promise/sure">Français</a> | 
  <a href="https://readme-i18n.com/ja/we-promise/sure">日本語</a> | 
  <a href="https://readme-i18n.com/ko/we-promise/sure">한국어</a> | 
  <a href="https://readme-i18n.com/pt/we-promise/sure">Português</a> | 
  <a href="https://readme-i18n.com/ru/we-promise/sure">Русский</a> | 
  <a href="https://readme-i18n.com/zh/we-promise/sure">中文</a>
</p>

# Sure: The personal finance app for everyone

<b>Get
involved: [Discord](https://discord.gg/36ZGBsxYEK) • [Website](https://sure.am) • [Issues](https://github.com/we-promise/sure/issues)</b>

> [!IMPORTANT]
> This repository is a community fork of the now-abandoned Maybe Finance project. <br />
> Learn more in their [final release](https://github.com/maybe-finance/maybe/releases/tag/v0.6.0) doc.

## Hackathon submission notes

### Faster local testing for Zakat and Sure

The hackathon team needed a way to test Zakat inside Sure and see edits while
the app was running. We found two problems in the local workflow.

- **Live edits depended on how Sure was started.** The hosting Compose file
  uses a prebuilt release image. The editable preview now has its own Compose
  configuration that starts Rails, PostgreSQL, Redis, Sidekiq, and Vite. Docker
  Compose Watch copies source edits into the Linux container. Vite updates the
  CSS or refreshes the page through the same localhost URL and handles browser
  reloads on its own. The PowerShell launcher also finds per-user Docker Desktop
  installs in terminals opened before Docker was installed.
- **Background-worker checks added work to page requests.** In self-hosted
  mode, Rails opened a fresh Redis connection to check availability on each
  page request. For super admins, the shared layout also fetched
  Sidekiq health details repeatedly because the default development cache
  discards entries between requests. The local preview now keeps these results
  briefly in memory. The Redis error page still checks connectivity directly,
  so it can detect recovery right away. These cache settings apply only to the
  local preview.

With Docker Desktop running, start the preview from PowerShell:

```powershell
.\bin\dev-local.ps1 -Prepare
```

The `-Prepare` flag sets up the local database on the first run. Open
[Sure on localhost](http://localhost:5173). Use `.\bin\dev-local.ps1` for later
runs. In **Settings → Preferences**, enable **Preview Features** to
show Zakat in the sidebar. See [Test Sure locally](LOCAL_TESTING.md) for the
sample data and browser walkthrough.

**What we verified.** We started the full local stack, checked the Zakat route
and database table, and confirmed that a temporary template edit reached Rails
and triggered a browser reload. On the successful run, the reload signal took
about 0.9 seconds and Rails served the updated HTML in about 1.4 seconds. Warm
responses for the public Privacy and Terms pages took 20–30 ms in a small
sample. One earlier request stalled during the edit check. These timings cover
local checks on one machine. Signed-in navigation and a controlled comparison
against the hackathon setup still need benchmarking.

### Individual submission · A clearer Zakat review

[Detailed submission report (English)](docs/Sure-Zakat-Submission-EN.md) · [تقرير التسليم المفصّل (العربية)](docs/Sure-Zakat-Submission-AR.md)

This pass makes it easier to see what Sure calculated and what still needs a
decision. The Zakat dashboard shows the current Nisab, estimated obligation,
and searchable Hawl details. The dashboard and wizard result open the same
expandable obligation breakdown. It shows each category's share of the
estimate, the eligible wealth behind it, and the evidence still missing.

**Calculate my Zakat** opens a modal over the dashboard. Sure finds the accounts
and assets available on the chosen assessment date, reuses saved facts, and
asks about one unresolved issue at a time. An estimate with missing evidence
shows a supported subtotal when available and can be saved as a draft.

Property, vehicle, and other asset forms can save a private Zakat purpose with
an effective date. For physical gold or silver, register the holding as an
**Other Asset** and record its metal details under **Zakat purpose**. Sure uses
the details applicable on the assessment date and counts a linked holding
once. Precious-metal investments still need confirmation of how they are held.
Choose **Add unregistered gold or silver** for additional physical holdings.

The modal and breakdown read the existing Rails Zakat report, which uses Sure's
dated ledger, asset valuations, exchange rates, and ownership evidence.
PostgreSQL stores private review snapshots and payment history. Hotwire and
Sure's dialog and disclosure components carry the same experience into English,
Arabic RTL, and dark mode. The advanced workspace remains available for detailed
evidence. See the [Zakat guide](docs/zakat.md) for the calculation method.

**Verification.** Before the obligation breakdown was added, 104 focused tests
passed with 818 assertions, and the wizard was checked in English on desktop and
in Arabic RTL on mobile. The final submission was pushed without running tests.

<div dir="rtl" lang="ar">

### التسليم الفردي · تجربة أوضح لمراجعة الزكاة

الهدف من هذه النسخة أن يَعرف المستخدم كيف وصل شور إلى تقدير الزكاة، وما المعلومات التي تحتاج إلى تأكيد. تعرض لوحة الزكاة النصاب الحالي وتقدير المبلغ المستحق وسجل الحول القابل للبحث. ويمكن فتح نافذة تفصيل الزكاة من اللوحة ومن نتيجة المراجعة لعرض مساهمة كل فئة ونسبتها من الإجمالي، ثم توسيعها للاطّلاع على الأصول الداخلة في الحساب وطريقة احتسابها.

يفتح زر **احسب زكاتي** نافذة تستفيد من الأصول والأرصدة المتاحة في تاريخ التقييم، وتطلب فقط المعلومات الناقصة. ويمكن حفظ غرض العقار أو السيارة أو الأصل الآخر مع تاريخ سريانه. يسترجع شور بيانات الذهب والفضة المسجّلين، وتبقى إضافة المقتنيات غير المسجّلة اختيارية. تظهر المبالغ المدعومة كتقدير جزئي عند نقص الأدلة، ويمكن حفظ مسودة للمتابعة.

تعتمد الواجهة على تقرير الزكاة الحالي في Rails وعلى سجلات الأرصدة والأسعار والملكية المؤرّخة. تُحفظ المراجعات والدفعات بصورة خاصة في PostgreSQL، وتستخدم الواجهة Hotwire ومكوّنات شور الحالية. تتوفر التجربة بالعربية من اليمين إلى اليسار وبالإنجليزية، مع دعم الوضع الداكن. تظل المراجعة المتقدمة متاحة لإدخال الأدلة التفصيلية.

**التحقق.** قبل إضافة نافذة تفصيل الزكاة، نجح ١٠٤ اختبارات محددة، وجُرّبت النافذة بالإنجليزية على الكمبيوتر وبالعربية على الهاتف. رُفعت النسخة النهائية دون تشغيل اختبارات إضافية.

### ملخص التحسينات

| التحسين | المشكلة التي حلّها |
| --- | --- |
| لوحة الزكاة | تعرض وضع الأموال والنصاب والحول والزكاة المتبقية في مكان واحد. |
| معالج الزكاة الذكي | يستبدل النماذج الطويلة بنافذة فوق لوحة الزكاة تسأل عن المعلومات الناقصة فقط. |
| اكتشاف الأصول تلقائيًا | يقلّل الحاجة إلى إعادة إدخال البيانات المالية المسجّلة في شور. |
| تصنيف الأصول عند إضافتها | يحفظ غرض الأصل وتاريخ سريان التصنيف لإعادة استخدامه في مراجعات الزكاة. |
| تبسيط إضافة الذهب والفضة | يعيد استخدام المعادن المسجّلة، ويجعل إضافة المعادن غير المسجّلة اختيارية. |
| تفصيل الزكاة المستحقة | يوضّح مساهمة كل فئة من الأصول في إجمالي مبلغ الزكاة. |
| متتبّع الحول | يوضّح الأموال التي اكتمل حولها والمعلومات التي تحتاج إلى مراجعة. |
| تسجيل دفعات الزكاة | يسجّل الدفعات الكاملة والجزئية ويعرض المبلغ المتبقي مع الاحتفاظ بسجل الدفعات. |
| تحسين دعم العربية | يدعم الاتجاه من اليمين إلى اليسار ويستخدم خط Tajawal محليًا. |
| تحسين الواجهة | يحسّن الاستجابة لأحجام الشاشات والانتقالات ودعم الوضع الداكن باستخدام مكوّنات شور. |
| تحسين بيئة التطوير | يسهّل التشغيل المحلي على Windows باستخدام Docker ويقلّل تكرار فحوص الخدمات. |
| التوثيق والاختبارات | يشرح التغييرات ويضيف اختبارات لحالات الاستخدام الجديدة. |

</div>

## Backstory

The [Maybe Finance](https://github.com/maybe-finance/maybe) (archived/abandoned repo) team spent most of 2021–2022 building a full-featured personal finance and wealth management app. It even included an “Ask an Advisor” feature that connected users with a real CFP/CFA — all included with your subscription.

The business end of things didn't work out, and so they stopped developing the app in mid-2023.

After spending nearly $1 million on development (employees, contractors, data providers, infra, etc.), the team open-sourced the app. Their goal was to let users self-host it for free — and eventually launch a hosted version for a small fee.

They actually did launch that hosted version … briefly.

That also didn’t work out — at least not as a sustainable B2C business — so now here we are: hosting a community-maintained fork to keep the codebase alive and see where this can go next.

Join us!

## Hosting Sure

Sure is a fully working personal finance app that can be [self hosted with Docker](docs/hosting/docker.md).
Sure can be accessed from a browser, the macOS desktop app, the mobile app, API
clients, and LLM agents. See [Sure Clients](docs/clients.md) for an overview.

## Forking and Attribution

This repo is a community fork of the archived Maybe Finance repo.
You’re free to fork it under the AGPLv3 license — but we’d love it if you stuck around and contributed here instead.

To stay compliant and avoid trademark issues:

- Be sure to include the original [AGPLv3 license](https://github.com/maybe-finance/maybe/blob/main/LICENSE) and clearly state in your README that your fork is based on Maybe Finance but is **not affiliated with or endorsed by** Maybe Finance Inc.
- "Maybe" is a trademark of Maybe Finance Inc. and therefore, use of it is NOT allowed in forked repositories (or the logo)

## Performance Issues

With data-heavy apps, inevitably, there are performance issues. We've set up a public dashboard showing the problematic requests seen on the demo site, along with the stacktraces to help debug them.

[https://www.skylight.io/app/applications/s6PEZSKwcklL/recent/6h/endpoints](https://oss.skylight.io/app/applications/s6PEZSKwcklL/recent/6h/endpoints)

Any contributions that help improve performance are very much welcome.

## Local Development Setup

**If you are trying to _self-host_ the app, [read this guide to get started](docs/hosting/docker.md).**

The instructions below are for developers to get started with contributing to the app.

### Requirements

- See `.ruby-version` file for required Ruby version
- PostgreSQL >9.3 (latest stable version recommended)
- Redis > 5.4 (latest stable version recommended)

### Getting Started
```sh
cd sure
cp .env.local.example .env.local
bin/setup
bin/dev

# Optionally, load demo data
rake demo_data:default
```

Visit http://localhost:3000 to view the app.

If you loaded the optional demo data, log in with these credentials:

- Email: `user@example.com`
- Password: `Password1!`

For further instructions, see guides below.

### Setup Guides

- [Mac dev setup](https://github.com/we-promise/sure/wiki/Mac-Dev-Setup-Guide)
- [Linux dev setup](https://github.com/we-promise/sure/wiki/Linux-Dev-Setup-Guide)
- [Windows dev setup](https://github.com/we-promise/sure/wiki/Windows-Dev-Setup-Guide)
- Dev containers - visit [this guide](https://code.visualstudio.com/docs/devcontainers/containers)

### One-click Install

Render expects each button target branch to have a `render.yaml` at the repository root. The branch-ready Blueprint files live in `branches/<branch-name>/render.yaml` in a separate repo and can be copied to each corresponding branch root.

| Option | What it deploys | `latest` | `stable` |
| --- | --- | --- | --- |
| **Sure - No AI** | Sure web, Sidekiq worker, Render Postgres, and Render Key Value. AI tokens are intentionally blank. | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-no-ai-latest) | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-no-ai) |
| **Sure - Simple AI** | Sure with OpenAI-backed AI settings, pgvector-ready Postgres, Sidekiq, and Render Key Value. Render prompts for the OpenAI token. | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-simple-ai-latest) | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-simple-ai) |
| **Sure - External AI** | Sure with external assistant settings plus AlphaClaw, which manages the OpenClaw gateway on Render. | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-external-ai-latest) | [![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/we-promise/sure-render-templates/tree/sure-external-ai) |

[![Run on PikaPods](https://www.pikapods.com/static/run-button.svg)](https://www.pikapods.com/pods?run=sure)

[![Deploy on Hostim](https://hostim.dev/img/deploy-button.svg)](https://console.hostim.dev/dashboard?preview=1&modal=1&template=sure)

## License and Trademarks

Maybe and Sure are both distributed under
an [AGPLv3 license](https://github.com/we-promise/sure/blob/main/LICENSE).
- "Maybe" is a trademark of Maybe Finance, Inc.
- "Sure" is not, and refers to this community fork.
