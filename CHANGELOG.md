# Changelog

All notable changes to this project will be documented in this file. This project doesn't follow any versioning scheme.

Add your changes to the Unreleased section and move them to the appropriate section when they are merged.

## Unreleased

- [AHMJ-525](https://torchbox.atlassian.net/browse/AHMJ-525) - Re-enable Wagtail AI
  - Reinstall `wagtail-ai`, now that `django-ai-core` lazy-loads its LLM provider SDKs, resolving the memory usage issue that led to its removal in TWE-712.
  - Put Wagtail AI behind a `WAGTAIL_AI_ENABLED` environment flag, off by default. Set it to `true` on any environment that should have Wagtail AI.
  - Add the AI button to the default rich text editor when the flag is on, and configure the `WAGTAIL_AI` `BACKENDS` it needs (`WAGTAIL_AI_MODEL_ID`, `WAGTAIL_AI_TOKEN_LIMIT`). `OPENAI_API_KEY` is always needed for the button.
  - Change the default model to `gpt-6-luna`.
  - Bump `any-llm-sdk` from 1.51.0 to 1.53.1.

## 2026-12-09

- [TWE-745](https://torchbox.atlassian.net/browse/TWE-745) - Security update: Wagtail 8.1.1 (GHSA-mmv3-g3fm-h5p5, GHSA-88jr-pf7x-vj57, GHSA-8wrj-7wfc-w73m, GHSA-g96j-c96w-95m3, GHSA-8983-74gw-2w3c, GHSA-c5rv-9mj8-cg2c, GHSA-qwfp-r47x-x94x)
- [TWE-742](https://torchbox.atlassian.net/browse/TWE-742) - Security update: Django 5.2.20 (CVE-2026-124827, CVE-2026-132092 and 5 others) and soupsieve 4.1.3 (4 CVEs)

## 2026-11-10

- [TWE-738](https://torchbox.atlassian.net/browse/TWE-738) - Security update: Django 5.2.19 (CVE-2026-108147, CVE-2026-111211, CVE-2026-111362, CVE-2026-113593, CVE-2026-113733, CVE-2026-114582)

## 2026-10-29

- [TWE-712](https://torchbox.atlassian.net/browse/TWE-712) - Remove Wagtail AI
  - Uninstall `wagtail-ai` (and its `django-ai-core` / `any-llm-sdk` dependencies) to resolve memory usage issues. To be revisited once upstream improvements are released.

## 2026-10-21

- [TWE-733](https://torchbox.atlassian.net/browse/TWE-733) - Security update: Wagtail 8.0.1
- [TWE-728](https://torchbox.atlassian.net/browse/TWE-728) - Upgrade Wagtail 7.4 → 8.0
  - Upgrade Python dependencies; upgrade platform to Python 3.14
  - Upgrade Node dependencies (Webpack, webpack-cli, webpack-dev-server and others)
  - Migrate Tailwind CSS to v4

## 2026-10-13

- [TWE-730](https://torchbox.atlassian.net/browse/TWE-730) - Django 5.2.18 security update

## 2026-05-21

- [TWE-711](https://torchbox.atlassian.net/browse/TWE-711) - Fix RelatedBlog error edge case

## 2026-05-13

- Fix 500 error on pages where a referenced page in a chooser block has been deleted

## 2026-03-26

- [TWE-682](https://torchbox.atlassian.net/browse/TWE-682) - Upgrade Wagtail to 7.3

## 2026-03-05

- [TWE-684](https://torchbox.atlassian.net/browse/TWE-684) - Security update: Wagtail 7.2.3, Django 5.2.12

## 2026-02-09

- Add support for screenshot images ([#414](https://github.com/torchbox/torchbox.com/pull/414))

## 2026-02-05

- Add Policy to security.txt ([#415](https://github.com/torchbox/torchbox.com/pull/415))

## 2026-01-20

- Several upgrades via [#412](https://github.com/torchbox/torchbox.com/pull/412)
  - Wagtail 7.1 → 7.2
  - Node.js 20 → 24
  - **Build & Infrastructure**:
    - Major Webpack ecosystem upgrade (Webpack 5.103+, CLI 6+, Dev Server 5+)
    - TypeScript upgrade (4.9 → 5.9)
    - Sass upgrade (1.95) with deprecation fixes and relative path refactoring
    - Stylelint upgrade (v13 → v16) and Prettier upgrade (v2 → v3)
    - Removed `clean-webpack-plugin` (replaced by native Webpack 5 functionality)
    - Added `django-upgrade` and `pyupgrade`
    - Updated `copy-webpack-plugin`, `mini-css-extract-plugin`, `eslint-webpack-plugin`
    - Updated loaders: `ts-loader`, `url-loader`, `css-loader`, `sass-loader`, `postcss-loader`
    - Updated PostCSS ecosystem: `postcss`, `autoprefixer`, `cssnano`, `postcss-custom-properties`
  - **Python Dependencies**:
    - Django ecosystem: `django-debug-toolbar` (6.1), `django-redis` (6.0), `redis` (7.1), `django-phonenumber-field` (8.4), `django-permissions-policy`
    - Wagtail ecosystem: `wagtail-markdown`, `wagtailmedia`
    - Monitoring: `sentry-sdk` (2.47), `scout-apm` (3.5)
    - AWS: `boto3`/`botocore` (1.42), `s3transfer` (0.16)
    - Utilities: `whitenoise` (6.11), `psycopg` (3.3), `beautifulsoup4`, `urllib3`, `Faker`, `phonenumbers`, `tblib`, `Werkzeug`
    - Tooling: `ruff` (0.14), `pre-commit`, `pudb`, `djhtml`
    - Documentation: `mkdocs-material` (9.7), `pymdown-extensions`
  - **Node Dependencies**:
    - Jest upgrade (v29 → v30)
    - Swiper upgrade (v11 → v12)
    - `cssnano` upgrade (v6 → v7)
    - `lite-youtube-embed` update

## 2026-01-13

- Update carbon.txt to v0.4 ([#413](https://github.com/torchbox/torchbox.com/pull/413))

## 2025-10-23

- Add VWO code to base page ([#401](https://github.com/torchbox/torchbox.com/pull/401))

## 2025-10-21

- Add carbon.txt ([#407](https://github.com/torchbox/torchbox.com/pull/407))
- Fix carbon.txt file ([#409](https://github.com/torchbox/torchbox.com/pull/409))

## 2025-10-06

- Pin Python version ([#406](https://github.com/torchbox/torchbox.com/pull/406))

## 2025-09-15

- Restore tags on BlogPage and BlogIndexPage ([#403](https://github.com/torchbox/torchbox.com/pull/403))

## 2025-09-09

- Wagtail 7.1 upgrade ([#404](https://github.com/torchbox/torchbox.com/pull/404))

## 2025-06-23

- Wagtail 7.0 upgrade [#396](https://github.com/torchbox/torchbox.com/pull/396)

---

## 2025 (pre-changelog 2025-06-04)

This changelog was started on 2025-06-04. Before that date, changes were not documented here.
