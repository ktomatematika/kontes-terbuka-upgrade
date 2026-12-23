<!-- KTOM REVIEW 5.6.2 | Record early feature coverage -->
# Step 3 source inventory

Compare with ktomatematika/kontes-terbuka at fcf48b95. This preview is limited to
GET /maintenance in development and test. The original root remains reserved for
welcome#index. GET /up stays independent of this layout.

## Shared code

| Source | Treatment | Check |
| --- | --- | --- |
| lib/detailed_logger.rb, config/initializers/require_logger.rb | Original formatter and Ajat instance. Explicitly require the Ruby logger. | DetailedLoggerTest and development formatter check |
| config/initializers/filter_parameter_logging.rb | Preserve password filtering and include auth_token, verification and salt. | Synthetic parameter filtering |
| config/initializers/time_parser.rb | Original scoped refinement, including partial matches and durations over 24 hours. | TimeParserTest and TimeParserScopeTest |
| config/initializers/date_to_indo.rb | Original strings and right padding. A minute value of 5 still displays as 50. Decide separately whether to change this behavior before using formatted deadlines. | DateToIndoTest |
| app/controllers/application_controller.rb | Guest branches only. Scope the Jakarta timezone to the request with Time.use_zone and retain the original month-based color selection. | MaintenanceTest checks the UTC year boundary and restoration |
| app/helpers/application_helper.rb | Port create_data_row, markdown_render, latex_and_markdown and latex_split. Skip empty split fragments before inspecting punctuation. | ApplicationHelperTest covers attributes, escaping and math |

## Page and assets

| Source | Treatment |
| --- | --- |
| app/views/application/maintenance.html.haml, _favicon.html.erb | Copy original page and metadata. |
| app/views/layouts/application.html.haml | Retain head, CSRF, body attributes, essential data, navbar logo, flash and yield. Render only links with working targets. Return the logo to root_path when the welcome page exists. |
| app/assets/images | Original logo, maintenance illustration and favicon tree. Normalize browserconfig.xml.erb line endings. |
| app/assets/stylesheets | Original _colors and body_attributes. Limit application.scss includes to shared styles. |
| app/assets/javascripts | Select jQuery 3.7.1 explicitly because the gem defaults to 1.12.4. Load only the preview dependencies, FlowType sizing and flash behavior. Keep the random_soal problem list, seconds-based choice and click handler. Use jQuery ready until navigation events are restored. Two clicks in the same second can display the same problem. |
| vendor/assets | Original FlowType, KaTeX scripts, stylesheet and fonts. No third-party network calls are needed. |

## Deferred owners

- Step 4 restores account lookups, current_user, login enforcement, authenticated colors and timezones, profile prompts and password concerns. Do not add private endpoints before their checks exist.
- Step 5 restores role checks, impersonation, audit identity, restricted menus and profiling controls. The original Application class is an authorization subject.
- Steps 6–9 own contest lookup, contest helpers, marking links, pagination, point icons and timer behavior against PostgreSQL intervals.
- Step 10 owns ZIP, TeX, file backup and PDF code. Step 11 owns delivery, workers, social templates and Mailgun tests.
- Step 12 verifies the remaining links, footer, navigation lifecycle and frontend assets, and retires the preview route when equivalent coverage exists. Analytics and external fonts remain disabled for local development.

## Browser acceptance

Use the existing SSH tunnel. In a desktop window and a narrow mobile viewport,
open /maintenance and check the logo, heading, illustration, problem and source.
After a second, click the illustration. Confirm one update and no missing asset
requests. In the browser console run the following on this local page to check
deterministic examples from the original array.

```js
show_prob(0)
console.assert(document.querySelector('.random-soal .katex-display'))
console.assert(document.querySelector('.random-soal .katex'))
show_prob(1)
console.assert(document.querySelector('.random-soal em').textContent === 'spesial')
```

Reload and verify the click behavior again. Check the console, network panel and
font rendering with third-party traffic blocked. Confirm /up remains available.
