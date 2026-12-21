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

# Step 5.2 — Global roles and administrator edits

Source remains `fcf48b95`. Step 5.1 browser testing on Chromium passed both registrations, owner editing, both searches, peer privacy and logout. Its screenshots are in the workspace under `browser-51/run.GCAV08fb`.

## Roles

Restore the original RolesController endpoints and manage template. Global memberships have neither a resource type nor a resource ID. Support veteran, panitia, marking_manager, problem_admin and admin. Marker remains specific to a LongProblem. Show empty groups so the first assignment is possible. Keep the membership count order and username sorting. Use forms with CSRF tokens for deletion. Remove only the requested join, preserving other users and scoped memberships.

An active admin must also have global panitia. Until other modules land, grant only the implemented admin operations. The marking manager has the three marker assignment policy actions, with routes deferred to Step 8. A problem admin receives the problem permissions when that module lands. Ordinary account updates and the OSN veteran checkbox keep their existing behavior.

AdminChanges serializes privileged writes using a transaction-scoped PostgreSQL advisory lock and rechecks the logged-in actor under a row lock. Grant only to verified accounts outside recovery. Reject duplicate grants, unknown roles, removal of panitia while any dependent grant remains, and removal of admin without another enabled global admin with panitia outside recovery. Audit entries use actor and target IDs, operation and outcome. These protections extend the original controller.

## Accounts

The original edit_credentials split adds only username and email to administrative edits. A change rotates the authentication token. Pending activation stays pending with the original eight-hour deadline. Pending recovery stays pending. Replace outstanding links through the local delivery path. Own credential edits require signing in again. Password changes and referrer prompts stay owner-only.

DELETE /users/:id stays unrouted. The legacy User has a dependent AboutUser with a Paperclip image. The current schema has no foreign key cleanup for about_users.user_id. Other tables already cascade, including contest entries, point transactions, temporary markings and notification preferences. Revisit with the AboutUser attachment port and verify file cleanup, role joins, contest dependencies and last-admin protection on disposable records before enabling deletion. No cascades or schema changes were added.

## Marker coverage and browser setup

MarkerPermissionsTest binds test-only models to the existing schema. It uses two contests, three persisted problems, real Rolify assignments and unsaved submission instances for CanCanCan checks. Recheck against the actual domain models in Steps 6–7 and run marker management and grading requests in Step 8.

Run `bash ~/codex-ws/browser-52/run.sh` from SSH with the Step 5.1 Chromium runtime installed. Within its disposable checkout the script registers and verifies admin001@example.invalid, then invokes `bin/rails runner ~/codex-ws/browser-52/bootstrap.rb` with the preview database prefix. The bootstrap refuses ordinary development databases and grants panitia before admin. The exit trap drops only the database that this run created, removing both synthetic accounts and all temporary grants. No seed, startup hook or persistent account receives access.

### Host verification

Clean clone `c49748b` passed all 39 tests, 677 assertions, zero failures, errors or skips (seed 53463). Both isolated check databases verified 154 catalog entries and 124 migration versions. Eager loading, /up, /maintenance, /users/sign and the guest redirect from /users passed.
