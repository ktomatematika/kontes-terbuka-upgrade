# Step 5.1 — User directory and account permissions

Baseline `b62597d` includes the strict-origin fix. Original reference `fcf48b95`. CanCanCan 3.7.1 and will_paginate 4.0.1 are the only dependency additions. No schema or seed changes.

## Authorization

- Keep the original Application subject and Ability method structure. Current sessions still require an enabled account, an exact token and no pending recovery. Each request preloads roles and color. Only a global panitia membership grants the staff read permissions. Scoped rows cannot supply them.
- UsersController authorizes the actual target before rendering or changing it. Unknown IDs, mismatched slugs and denied member requests return 404. Guests are redirected to login. The legacy hide_disabled option requires index_full and returns 403 for participants.
- Preserve owner actions, including password and referrer updates. Staff read access alone never permits editing another account. Existing role prerequisite checks remain in User. Step 5.2 owns role changes, administrator updates and scoped marker checks. Step 5.3 owns impersonation. Contest and submission rules await their models.

## Original screens

- Restore the Users link, index, pagination helper, pagination styles, row classes and clickable rows. Replace Turbolinks events with jQuery ready, encode the search value, and add keyboard-accessible username links. Keep username and full-name search, enabled-only results in username order, and 50 rows per page. The original toggle never changed the final enabled filter, so omit it.
- Participants see username, province, status and school on enabled peer profiles. The original full-name search can reveal matches even when names are hidden. Full name and email render only on the owner's own profile or with staff access. Staff may open disabled accounts directly. Non-HTML directory and profile requests are rejected.
- Keep Step 4 navigation, strict-origin and CSRF protection. Defer history, transactions, points, uploads and notifications to their owning modules.

## Verification

The isolated Step 4 baseline passed 28 tests and 415 assertions. Run bin/verify with the check prefix on port 3100. AbilityTest covers owner-only mutations. AccountsTest covers the changed peer profile and protected actions. DirectoryTest covers guest redirects, filtering, pagination, malformed input, private fields, staff revocation and scoped roles. Repeat the participant and staff browser checks at Step 5.4 before sign-off.

### Verified on the development host

Clean clones on the isolated check databases passed the following runs.

| Commit | Tests | Assertions | Failures / errors / skips |
| --- | ---: | ---: | --- |
| `5ea50b6` owner checks | 29 | 434 | 0 / 0 / 0 |
| `049ff4e` directory and profiles | 33 | 512 | 0 / 0 / 0 |

Both databases matched 154 catalog entries and 124 migration versions. Eager loading and the HTTP checks for /up, /maintenance and /users/sign passed. The directory run also confirmed that GET /users redirects guests to login. Browser acceptance and activation remain scheduled for 5.4.
