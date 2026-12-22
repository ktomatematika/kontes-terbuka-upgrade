<!-- KTOM REVIEW 5.6.3 | Record contest and parity coverage -->
# Step 10.5 — Welcome and member home

Based on fcf48b95 and the Step 10 upgrade. No schema change or external delivery is needed.

- Guest root renders welcome/index. The original logo, background, Indonesian content, two pairs of account actions, features, testimonials and contact link are retained. The online feature describes the original email workflow. Delivery is still local-only pending Step 11.
- Authenticated root goes to /home. The /rumah and /utama aliases use the same protected action. An explicit login destination still takes precedence. Profile links use the existing username navigation. Impersonation uses the effective member and retains the banner.
- Contest.next_contest and next_important_contest keep the original ordering by end and feedback deadlines. The recent list includes the last eight strictly ended contests. The announcement uses Jakarta time. Member dates use the existing to_indo formatter and request timezone. The displayed end is capped at the global deadline. Authorization stays server-side.
- Copied welcome-bg.jpg unchanged. Adapted welcome and home stylesheets and Haml, controllers, asset manifests, routes, welcome.js, home.js and the countdown portion of date_methods.js. Rails renders the localized labels. JavaScript uses ISO 8601 with offsets and updates only the current page. Refresh to fetch a newly released result or select the next contest.
- No month grid exists in either original template. FAQ, book, sponsored content, external widgets, and the wider navigation review remain Step 12 work. The original guest and home controller cases are covered by HomepageTest. Account and impersonation tests now check the welcome page and effective greeting.
