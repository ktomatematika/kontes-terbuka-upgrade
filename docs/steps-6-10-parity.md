<!-- KTOM REVIEW 5.6.3 | Record contest and parity coverage -->
# Contest workflow parity

Source revision fcf48b957dd549be9c3e38691856883e187656ec. The development schema is unchanged. Only development and test expose these routes. No production worker, live outbound email, payment service or deployment hook is required.

## Behavior to check

| Area | Preserved behavior and adaptations | Tests |
| --- | --- | --- |
| Contests | Original ID slugs, Indonesian dates, three-month index horizon, ten items per page, rule tokens and four ordered timestamps. Date display pads on the left. PostgreSQL timer is an interval. Direct enrollment requires an active contest, current identity and a unique pair. | ContestsTest, DateToIndoTest |
| Submissions | Original problem numbering, local math, leading zeros, server-side deadlines and nested page fields. UserContest and Contest retain inclusive SQL scopes. The request guard also checks the exclusive contest page deadline. The personal deadline and problem end are inclusive. Enrollment locking serializes duplicate writes. | SubmissionsTest, MarkerPermissionsTest |
| Grading | Rolify scopes a marker to the assigned long problem. A marking manager can oversee all problems. Blank fields are preserved and a dash clears a mark. Reject invalid marks or mixed problem IDs atomically. Missing short submissions count zero. A stored blank uses empty_score. | GradingTest |
| Publication | Manual release needs an ended contest and feedback question. result_time alone does not release results. PostgreSQL ranks tied totals equally with gaps. Province filtering preserves the contest rank. Medal cutoffs include equality. | PublicationTest |
| Files | Original relative contest layout below private storage. MIME detection replaces Paperclip. Python zipfile preserves binary content. TeX runs in a temporary directory under Landlock with a restricted environment, shell escape disabled and resource limits. Offline Chromium replaces WickedPdf and remote styles. AboutUser shows a scaled private original in the owner interface. | DocumentsTest |

## Remaining work

- Jobs, reminders, participant feedback collection, certificates, points, result refresh queues and notification services belong to Step 11. No job is enqueued by these models.
- The welcome calendar, organizer summary, bulk destructive problem tools, continuous countdown, full About directory, exact visual parity and remaining navigation belong to the screens review. The original animated header is currently a static status and timestamp. Verify legacy account deletion and role cleanup separately before exposing deletion.
- Production readiness requires staging files, prior filename and MIME variants, file migration, old queued payloads, storage recovery, proxy size limits, large archives and load tests. Uploaded TeX and ZIP features require further security review before public use. Results and ZIP responses are generated synchronously. A browser run against disposable local data does not establish compatibility with production data.
- AboutUser stores normalized original filenames and renders images at 150px. Existing Paperclip derivatives need a migration decision. Step 10 retains the earlier application audit logger. Historical PaperTrail versions and notification side effects are outside this local checkpoint.

## File inventory

Compared to the source tree at the revision above. Adaptations cover Rails 8, active feature dependencies, authorization and isolated storage. New tests combine original scenarios with request and permission assertions. Unlisted source files retain their previous or pending status.

### Adapted

- `README.md`
- `app/assets/javascripts/application.js`
- `app/assets/javascripts/contest_result_tabs.js`
- `app/assets/javascripts/contests_katex_render.js`
- `app/assets/stylesheets/application.scss`
- `app/controllers/about_users_controller.rb`
- `app/controllers/contests_controller.rb`
- `app/controllers/feedback_questions_controller.rb`
- `app/controllers/long_problems_controller.rb`
- `app/controllers/long_submissions_controller.rb`
- `app/controllers/roles_controller.rb`
- `app/controllers/short_problems_controller.rb`
- `app/controllers/short_submissions_controller.rb`
- `app/controllers/temporary_markings_controller.rb`
- `app/controllers/user_contests_controller.rb`
- `app/helpers/contests_helper.rb`
- `app/models/ability.rb`
- `app/models/about_user.rb`
- `app/models/concerns/contest_attributes.rb`
- `app/models/concerns/contest_files.rb`
- `app/models/concerns/user_contest_scope.rb`
- `app/models/contest.rb`
- `app/models/feedback_question.rb`
- `app/models/long_problem.rb`
- `app/models/long_submission.rb`
- `app/models/short_problem.rb`
- `app/models/short_submission.rb`
- `app/models/submission_page.rb`
- `app/models/temporary_marking.rb`
- `app/models/user.rb`
- `app/models/user_contest.rb`
- `app/services/tex_reader.rb`– from `app/tasks/tex_reader.rb`
- `app/services/zip_file_generator.rb`– from `lib/zip_file_generator.rb`
- `app/views/about_users/_form.html.haml`
- `app/views/about_users/edit.html.haml`
- `app/views/contests/_all_results.html.haml`
- `app/views/contests/_edit.html.haml`
- `app/views/contests/_long_problems.html.haml`
- `app/views/contests/_own_results.html.haml`
- `app/views/contests/_results.html.haml`
- `app/views/contests/_same_province_results.html.haml`
- `app/views/contests/_short_problems.html.haml`
- `app/views/contests/admin.html.haml`
- `app/views/contests/download_results.html.erb`
- `app/views/contests/index.html.haml`
- `app/views/contests/show.html.haml`
- `app/views/feedback_questions/_manage.html.haml`
- `app/views/layouts/application.html.haml`
- `app/views/long_problems/_manage.html.haml`
- `app/views/long_problems/edit.html.haml`
- `app/views/long_submissions/_manage.html.haml`
- `app/views/long_submissions/_upload.html.haml`
- `app/views/long_submissions/mark.html.haml`
- `app/views/roles/assign_markers.html.haml`
- `app/views/short_problems/_manage.html.haml`
- `app/views/short_problems/edit.html.haml`
- `app/views/temporary_markings/new_on_long_problem.html.haml`
- `app/views/user_contests/new.html.haml`
- `app/views/users/show.html.haml`
- `config/application.rb`
- `config/default_rules.md`– from `app/assets/social.json`
- `config/environments/test.rb`
- `config/initializers/date_to_indo.rb`
- `config/initializers/filter_parameter_logging.rb`
- `config/routes.rb`
- `test/test_helper.rb`

### Copied unchanged

- `app/assets/images/1hal1soal.png`
- `app/assets/images/logo-hires.png`
- `app/assets/stylesheets/award_colors.scss`
- `app/assets/stylesheets/contests.scss`
- `app/helpers/long_problems_helper.rb`
- `app/models/concerns/problem_times_validation.rb`
- `app/views/contests/new.html.haml`
- `test/fixtures/files/a.pdf`– from `test/support/a.pdf`
- `test/fixtures/files/a.tex`– from `test/support/a.tex`

### Added to the upgrade

- `app/controllers/concerns/grading.rb`
- `app/controllers/concerns/problem_management.rb`
- `app/models/concerns/private_files.rb`
- `bin/compile-tex`
- `bin/results-pdf`
- `bin/setup-tex`
- `test/integration/contests_test.rb`
- `test/integration/documents_test.rb`
- `test/integration/grading_test.rb`
- `test/integration/marker_permissions_test.rb`
- `test/integration/publication_test.rb`
- `test/integration/submissions_test.rb`
- `test/libs/date_to_indo_test.rb`
