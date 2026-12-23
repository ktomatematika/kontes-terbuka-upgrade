<!-- KTOM REVIEW 5.6.1 | Explain setup and review order -->
# KTOM Step 11.6 review

Start with the production snapshot `542c1f83`. The first commit removes 61 paths. The other 26 commits each cover one feature area. Only the final tree is intended to run as a whole.

Search for `KTOM REVIEW` and a number such as `2.1.1`. Each marker applies to the block that follows. A single marker can cover a whole new file. For data files and formats without safe comments, use the file list under the number.

The original Capistrano recipes remain for historical comparison. Their Unicorn restart commands and deployment targets are obsolete. Do not deploy this branch.

## 1 · Deletions

This pass keeps 39 files removed by the earlier review and restores 6 edited files byte-for-byte. Archived templates, old install commands, disabled provider code and historical test helpers are reference material. The current Rails environment does not load the former service integrations. Do not run the old deployment or provisioning commands.

## 2.1 · Boot Rails 8.1 with Ruby 3.4

### 2.1.1 · Select Ruby, Rails, PostgreSQL and Puma

The GitHub source shortcut stays in the Gemfile. Rails accepts the 8.1 series and the lockfile selects 8.1.4.1. Ruby uses 3.4.13.

- [.ruby-version](.ruby-version)
- [Gemfile](Gemfile)
- [Gemfile.lock](Gemfile.lock)

### 2.1.2 · Keep the original asset and template stack

Haml, jQuery, Bootstrap 3 and Sprockets still render the existing pages. SassC compiles their styles.

- [Gemfile](Gemfile)

### 2.1.3 · Keep pagination, roles and password checks

Explicit CSV and OpenStruct gems cover extracted libraries. Rolify, CanCanCan and bcrypt use existing records.

- [Gemfile](Gemfile)

### 2.1.4 · Boot the Rails components KTOM uses

Remove the VM bind override and Unicorn hooks. Rails loads its server and the application selects its railties.

- [bin/rails](bin/rails)
- [config.ru](config.ru)
- [config/application.rb](config/application.rb)

### 2.1.5 · Separate development and test settings

Keep generated files and keys out of Git. Reload in development and eager-load in tests.

- [.gitignore](.gitignore)
- [config/environments/development.rb](config/environments/development.rb)
- [config/environments/test.rb](config/environments/test.rb)

## 2.2 · Isolate the local server and PostgreSQL

### 2.2.1 · Prepare the local toolchain

Install the selected Ruby and PostgreSQL prerequisites on the development host.

- [bin/setup-server](bin/setup-server)

### 2.2.2 · Use the private PostgreSQL socket

Reject URL overrides and give each check its own development and test databases.

- [config/database.yml](config/database.yml)
- [config/systemd/ktom-postgresql.service](config/systemd/ktom-postgresql.service)

### 2.2.3 · Manage the local services

Install and check the user-level units for the database and the Rails site.

- [bin/check-services](bin/check-services)
- [bin/install-services](bin/install-services)
- [config/systemd/ktom-upgrade.service](config/systemd/ktom-upgrade.service)

## 2.3 · Check the legacy schema before loading examples

### 2.3.1 · Compare the database catalog

Check the tables, indexes, constraints and migration history against the saved inventory.

- [db/legacy/baseline.rb](db/legacy/baseline.rb)
- [db/legacy/inventory.sql](db/legacy/inventory.sql)
- [db/legacy/inventory.txt](db/legacy/inventory.txt)

### 2.3.2 · Load reference records safely

Prepare only eligible local databases and seed the rows expected by existing associations.

- [bin/prepare-legacy-schema](bin/prepare-legacy-schema)
- [db/seeds.rb](db/seeds.rb)

### 2.3.3 · Rehearse startup and verification

Exercise schema setup, the test suite and HTTP routes in isolation.

- [bin/step2](bin/step2)
- [bin/verify](bin/verify)

## 2.4 · Map the original URLs and load the initializers

### 2.4.1 · Keep the original entry points

Expose health separately. Limit the application routes and maintenance preview to development and test.

- [config/routes.rb](config/routes.rb)

### 2.4.2 · Map accounts, roles and public pages

Preserve the account URLs and Indonesian aliases while constraining user identifiers.

- [config/routes.rb](config/routes.rb)

### 2.4.3 · Route contest resources

Keep the original resource and helper names. Feedback question edits keep a contest ID because the controller scopes the record through that contest.

- [config/routes.rb](config/routes.rb)

### 2.4.4 · Filter account details from logs

Keep the original logger initializer. Mask account links, passwords and uploads in request logs.

- [config/initializers/filter_parameter_logging.rb](config/initializers/filter_parameter_logging.rb)

### 2.4.5 · Load dates and social text

Preserve the Indonesian date names and existing social data. Pad clock digits on the left to prevent impossible contest deadlines.

- [config/initializers/date_to_indo.rb](config/initializers/date_to_indo.rb)
- [config/initializers/social_media_text.rb](config/initializers/social_media_text.rb)

## 2.5 · Provide local document and worker commands

### 2.5.1 · Inspect local jobs and accounts

Run the local contest worker, inspect captured account messages and review older records.

- [bin/account-message](bin/account-message)
- [bin/local-contest-worker](bin/local-contest-worker)
- [bin/review-legacy](bin/review-legacy)

### 2.5.2 · Compile problem documents

Prepare the local TeX tools and restrict file access during compilation.

- [bin/compile-tex](bin/compile-tex)
- [bin/setup-tex](bin/setup-tex)

### 2.5.3 · Render previews and PDFs

Generate thumbnails and printable output with local tools.

- [bin/profile-thumbnail](bin/profile-thumbnail)
- [bin/results-pdf](bin/results-pdf)

## 3.1 · Resolve the signed-in account and impersonation

### 3.1.1 · Resolve the signed-in account

Check the cookie against an active account before granting access to protected pages.

- [app/controllers/application_controller.rb](app/controllers/application_controller.rb)

### 3.1.2 · Separate impersonation from identity

Keep the actor available for authorization and record impersonation outcomes.

- [app/controllers/application_controller.rb](app/controllers/application_controller.rb)

### 3.1.3 · Check credentials under a lock

Serialize failure counts and token changes while preserving login messages.

- [app/controllers/sessions_controller.rb](app/controllers/sessions_controller.rb)

### 3.1.4 · Manage cookies and redirects

Renew the session after login, clear it on logout and constrain return destinations.

- [app/controllers/sessions_controller.rb](app/controllers/sessions_controller.rb)

## 3.2 · Register users and verify or reset credentials

### 3.2.1 · Register and edit accounts

Preserve the form fields while limiting which account and attributes may change.

- [app/controllers/users_controller.rb](app/controllers/users_controller.rb)
- [app/models/user.rb](app/models/user.rb)

### 3.2.2 · Verify users and reset passwords

Check expiring credentials inside the transaction before changing account state.

- [app/controllers/concerns/user_password_controller.rb](app/controllers/concerns/user_password_controller.rb)
- [app/models/concerns/user_password_verification.rb](app/models/concerns/user_password_verification.rb)

### 3.2.3 · Keep account lookup models loadable

Drop the unavailable versioning macro from color, province and status records.

- [app/models/color.rb](app/models/color.rb)
- [app/models/province.rb](app/models/province.rb)
- [app/models/status.rb](app/models/status.rb)

## 3.3 · Restrict role changes and scoped marking

### 3.3.1 · Protect administrative changes

Require an administrator for referrer resets and record the outcome.

- [app/controllers/concerns/admin_changes.rb](app/controllers/concerns/admin_changes.rb)
- [app/controllers/referrers_controller.rb](app/controllers/referrers_controller.rb)
- [app/models/referrer.rb](app/models/referrer.rb)

### 3.3.2 · Separate global and problem roles

Distinguish global assignments from marker roles attached to individual problems.

- [app/controllers/roles_controller.rb](app/controllers/roles_controller.rb)
- [app/models/role.rb](app/models/role.rb)

### 3.3.3 · Evaluate permissions

Check account state, impersonation and the resource before granting a capability.

- [app/models/ability.rb](app/models/ability.rb)

## 3.4 · Manage contests, timers and enrollment

### 3.4.1 · Maintain the contest lifecycle

Validate contest times and keep job and file cleanup tied to contest changes.

- [app/controllers/contests_controller.rb](app/controllers/contests_controller.rb)
- [app/models/contest.rb](app/models/contest.rb)

### 3.4.2 · Enroll participants

Check the account, contest and permitted participation window together.

- [app/controllers/user_contests_controller.rb](app/controllers/user_contests_controller.rb)
- [app/models/user_contest.rb](app/models/user_contest.rb)

### 3.4.3 · Display contest state

Adapt the helpers used by participants, markers and contest organizers.

- [app/helpers/contests_helper.rb](app/helpers/contests_helper.rb)

## 3.5 · Scope submissions and grading to the right problem

### 3.5.1 · Edit problems in their contest

Keep numbering, statements and score limits consistent with existing submissions.

- [app/controllers/long_problems_controller.rb](app/controllers/long_problems_controller.rb)
- [app/controllers/short_problems_controller.rb](app/controllers/short_problems_controller.rb)
- [app/models/long_problem.rb](app/models/long_problem.rb)
- [app/models/short_problem.rb](app/models/short_problem.rb)

### 3.5.2 · Record short answers

Match the participant and the problem to the same contest.

- [app/controllers/short_submissions_controller.rb](app/controllers/short_submissions_controller.rb)
- [app/models/short_submission.rb](app/models/short_submission.rb)

### 3.5.3 · Store long answers and pages

Validate uploads and clean up stored pages on rollback or removal.

- [app/controllers/long_submissions_controller.rb](app/controllers/long_submissions_controller.rb)
- [app/models/long_submission.rb](app/models/long_submission.rb)
- [app/models/submission_page.rb](app/models/submission_page.rb)

### 3.5.4 · Save provisional marks

Scope marking changes to the assigned problem and submission.

- [app/controllers/temporary_markings_controller.rb](app/controllers/temporary_markings_controller.rb)
- [app/models/temporary_marking.rb](app/models/temporary_marking.rb)

## 3.6 · Compute rankings and collect feedback

### 3.6.1 · Calculate results and points

Keep ranking and point data tied to the contest and its participants.

- [app/models/concerns/contest_attributes.rb](app/models/concerns/contest_attributes.rb)
- [app/models/concerns/user_contest_scope.rb](app/models/concerns/user_contest_scope.rb)
- [app/models/point_transaction.rb](app/models/point_transaction.rb)

### 3.6.2 · Maintain feedback questions

Constrain edits and copying to the intended contest.

- [app/controllers/feedback_questions_controller.rb](app/controllers/feedback_questions_controller.rb)
- [app/models/feedback_question.rb](app/models/feedback_question.rb)

### 3.6.3 · Collect feedback answers

Check the response window and participant before saving or exporting answers.

- [app/controllers/feedback_answers_controller.rb](app/controllers/feedback_answers_controller.rb)
- [app/models/feedback_answer.rb](app/models/feedback_answer.rb)

## 3.7 · Keep files private and generate documents locally

### 3.7.1 · Store contest files privately

Resolve files under controlled storage and enforce the expected file types.

- [app/models/concerns/contest_files.rb](app/models/concerns/contest_files.rb)
- [app/models/concerns/private_files.rb](app/models/concerns/private_files.rb)

### 3.7.2 · Read and compile problem sources

Keep the problem parser and compile in a temporary directory.

- [app/tasks/tex_reader.rb](app/tasks/tex_reader.rb)

### 3.7.3 · Build archives

Collect the selected files into a ZIP for authorized downloads.

- [lib/zip_file_generator.rb](lib/zip_file_generator.rb)

## 3.8 · Schedule contest work and capture outgoing messages

### 3.8.1 · Schedule contest work

Use the existing job records with a local worker and contest-specific handlers.

- [app/models/concerns/contest_job_specifics.rb](app/models/concerns/contest_job_specifics.rb)
- [app/models/concerns/contest_jobs.rb](app/models/concerns/contest_jobs.rb)
- [app/models/contest_job.rb](app/models/contest_job.rb)

### 3.8.2 · Manage subscriptions

Check ownership and unsubscribe tokens before changing preferences.

- [app/controllers/user_notifications_controller.rb](app/controllers/user_notifications_controller.rb)
- [app/models/notification.rb](app/models/notification.rb)
- [app/models/user_notification.rb](app/models/user_notification.rb)

### 3.8.3 · Prepare certificates and backups

Use locally generated documents and private contest files.

- [app/tasks/certificate_manager.rb](app/tasks/certificate_manager.rb)
- [app/tasks/contest_file_backup.rb](app/tasks/contest_file_backup.rb)

### 3.8.4 · Capture outgoing messages

Keep the email call sites and store local messages without contacting Mailgun.

- [app/tasks/email_notifications.rb](app/tasks/email_notifications.rb)
- [lib/mailgun.rb](lib/mailgun.rb)

## 3.9 · Render public pages and inspect historical records

### 3.9.1 · Manage committee portraits

Preserve the div and concat loop. Serve a thumbnail through an authorized storage path and keep the original image private.

- [app/controllers/about_users_controller.rb](app/controllers/about_users_controller.rb)
- [app/helpers/about_users_helper.rb](app/helpers/about_users_helper.rb)
- [app/models/about_user.rb](app/models/about_user.rb)

### 3.9.2 · Render public and account pages

Adapt the home, welcome and directory helpers to the available data.

- [app/controllers/home_controller.rb](app/controllers/home_controller.rb)
- [app/helpers/application_helper.rb](app/helpers/application_helper.rb)
- [app/helpers/users_helper.rb](app/helpers/users_helper.rb)

### 3.9.3 · Inspect legacy records

Report incompatible historical records for review without rewriting them.

- [app/services/legacy_review.rb](app/services/legacy_review.rb)

## 4.1 · Load shared assets and render navigation and errors

### 4.1.1 · Load assets explicitly

Order scripts and styles so the required dependencies load before page code.

- [app/assets/config/manifest.js](app/assets/config/manifest.js)
- [app/assets/javascripts/application.js](app/assets/javascripts/application.js)
- [app/assets/stylesheets/application.scss](app/assets/stylesheets/application.scss)

### 4.1.2 · Render the shared layout

Preserve navigation, colors and icons with local asset references.

- [app/assets/javascripts/clickable_row.js](app/assets/javascripts/clickable_row.js)
- [app/assets/javascripts/colors.js](app/assets/javascripts/colors.js)
- [app/assets/stylesheets/body_attributes.scss](app/assets/stylesheets/body_attributes.scss)
- [app/views/layouts/application.html.haml](app/views/layouts/application.html.haml)

### 4.1.3 · Serve static errors

Give common HTTP errors a page that can load independently of Rails.

- [public/400.html](public/400.html)
- [public/403.html](public/403.html)
- [public/404.html](public/404.html)
- [public/422.html](public/422.html)
- [public/500.html](public/500.html)
- [public/503.html](public/503.html)

## 4.2 · Keep guest pages and the public directory usable

### 4.2.1 · Render the welcome page

Initialize the guest page when the document is ready and keep its responsive layout.

- [app/assets/javascripts/welcome.js](app/assets/javascripts/welcome.js)
- [app/assets/stylesheets/welcome.scss](app/assets/stylesheets/welcome.scss)
- [app/views/welcome/index.html.haml](app/views/welcome/index.html.haml)

### 4.2.2 · Display FAQ entries

Keep the original FAQ data and relative links. Run the existing interactions when the document loads.

- [app/assets/javascripts/faq.js](app/assets/javascripts/faq.js)
- [app/assets/stylesheets/faq.scss](app/assets/stylesheets/faq.scss)
- [app/views/home/faq.html.haml](app/views/home/faq.html.haml)

### 4.2.3 · Show public information

Adapt the committee directory, book and donation views to the new asset paths.

- [app/assets/javascripts/about_us.js](app/assets/javascripts/about_us.js)
- [app/views/home/about.html.haml](app/views/home/about.html.haml)
- [app/views/home/book.html.haml](app/views/home/book.html.haml)
- [app/views/home/donate.html.haml](app/views/home/donate.html.haml)

## 4.3 · Show deadlines on the dashboard and contest pages

### 4.3.1 · Update the contest clock

Parse times consistently and refresh contest controls around deadlines.

- [app/assets/javascripts/contests_katex_render.js](app/assets/javascripts/contests_katex_render.js)
- [app/assets/javascripts/contests_show.js](app/assets/javascripts/contests_show.js)
- [app/assets/javascripts/date_methods.js](app/assets/javascripts/date_methods.js)
- [app/assets/javascripts/update_regularly.js](app/assets/javascripts/update_regularly.js)

### 4.3.2 · Populate the dashboard

Keep the home page and featured problem usable on full page loads.

- [app/assets/javascripts/home.js](app/assets/javascripts/home.js)
- [app/assets/javascripts/random_soal.js](app/assets/javascripts/random_soal.js)
- [app/assets/stylesheets/home.scss](app/assets/stylesheets/home.scss)
- [app/views/home/index.html.haml](app/views/home/index.html.haml)

### 4.3.3 · Present contest and enrollment state

Use the current participation window when showing actions and deadlines.

- [app/views/contests/_header.html.haml](app/views/contests/_header.html.haml)
- [app/views/contests/index.html.haml](app/views/contests/index.html.haml)
- [app/views/contests/show.html.haml](app/views/contests/show.html.haml)
- [app/views/user_contests/new.html.haml](app/views/user_contests/new.html.haml)

## 4.4 · Handle account forms, profiles and notification preferences

### 4.4.1 · Validate account forms

Adapt sign-in, registration and password forms to the loaded validation library.

- [app/assets/javascripts/password_validator.js](app/assets/javascripts/password_validator.js)
- [app/assets/javascripts/sign.js](app/assets/javascripts/sign.js)
- [app/assets/javascripts/sign_validator.js](app/assets/javascripts/sign_validator.js)
- [app/assets/stylesheets/sign.scss](app/assets/stylesheets/sign.scss)
- [app/views/sessions/_new.html.haml](app/views/sessions/_new.html.haml)
- [app/views/users/_new.html.haml](app/views/users/_new.html.haml)
- [app/views/users/change_password.html.haml](app/views/users/change_password.html.haml)
- [app/views/users/reset_password.html.haml](app/views/users/reset_password.html.haml)

### 4.4.2 · Display and edit profiles

Keep directory navigation and account fields connected to the correct user.

- [app/assets/javascripts/users_index.js](app/assets/javascripts/users_index.js)
- [app/views/about_users/_form.html.haml](app/views/about_users/_form.html.haml)
- [app/views/about_users/edit.html.haml](app/views/about_users/edit.html.haml)
- [app/views/users/_show_user_info.html.haml](app/views/users/_show_user_info.html.haml)
- [app/views/users/edit.html.haml](app/views/users/edit.html.haml)
- [app/views/users/show.html.haml](app/views/users/show.html.haml)

### 4.4.3 · Manage roles

Use explicit form actions for administrative and marker assignments.

- [app/views/home/admin.html.haml](app/views/home/admin.html.haml)
- [app/views/roles/assign_markers.html.haml](app/views/roles/assign_markers.html.haml)
- [app/views/roles/manage.html.haml](app/views/roles/manage.html.haml)

### 4.4.4 · Save notification preferences

Keep checkbox changes and the ordinary form submission path available.

- [app/assets/javascripts/notifications_checkbox.js](app/assets/javascripts/notifications_checkbox.js)
- [app/views/user_notifications/index.html.haml](app/views/user_notifications/index.html.haml)

## 4.5 · Edit problems, upload pages and enter marks

### 4.5.1 · Edit problem details

Keep raw and formatted problem views. Use the original collection routes and ordinary forms for actions that require DELETE.

- [app/views/long_problems/_manage.html.haml](app/views/long_problems/_manage.html.haml)
- [app/views/long_problems/edit.html.haml](app/views/long_problems/edit.html.haml)
- [app/views/short_problems/_manage.html.haml](app/views/short_problems/_manage.html.haml)
- [app/views/short_problems/edit.html.haml](app/views/short_problems/edit.html.haml)

### 4.5.2 · Upload submission pages

Use multipart fields that preserve the page order and selected files.

- [app/views/long_submissions/_manage.html.haml](app/views/long_submissions/_manage.html.haml)
- [app/views/long_submissions/_upload.html.haml](app/views/long_submissions/_upload.html.haml)
- [app/views/long_submissions/new.html.haml](app/views/long_submissions/new.html.haml)

### 4.5.3 · Enter scores

Keep the scheme, ZIP and help links. Send final and provisional marks through the original problem routes.

- [app/views/long_submissions/mark.html.haml](app/views/long_submissions/mark.html.haml)
- [app/views/temporary_markings/new_on_long_problem.html.haml](app/views/temporary_markings/new_on_long_problem.html.haml)

## 4.6 · Publish results and export feedback and certificates

### 4.6.1 · Present results and organizer controls

Keep the result tabs, downloads and contest summary connected to their actions.

- [app/assets/javascripts/contest_result_tabs.js](app/assets/javascripts/contest_result_tabs.js)
- [app/views/contests/_downloads.html.haml](app/views/contests/_downloads.html.haml)
- [app/views/contests/_edit.html.haml](app/views/contests/_edit.html.haml)
- [app/views/contests/_misc.html.haml](app/views/contests/_misc.html.haml)
- [app/views/contests/admin.html.haml](app/views/contests/admin.html.haml)

### 4.6.2 · Format printable and exported results

Prepare the result PDF, certificate template and participant data for export.

- [app/views/contests/certificate.html.erb](app/views/contests/certificate.html.erb)
- [app/views/contests/download_results.html.erb](app/views/contests/download_results.html.erb)
- [app/views/user_contests/download_certificates_data.csv.haml](app/views/user_contests/download_certificates_data.csv.haml)

### 4.6.3 · Manage feedback and export answers

Keep question editing and response downloads aligned with their scoped routes.

- [app/views/feedback_answers/download_on_contest.csv.haml](app/views/feedback_answers/download_on_contest.csv.haml)
- [app/views/feedback_answers/new_on_contest.haml](app/views/feedback_answers/new_on_contest.haml)
- [app/views/feedback_questions/_manage.html.haml](app/views/feedback_questions/_manage.html.haml)
- [app/views/feedback_questions/edit.html.haml](app/views/feedback_questions/edit.html.haml)

## 5.1 · Build the isolated test environment

### 5.1.1 · Isolate the test environment

Check the database target and configure Rails test setup before running examples.

- [test/support/check_bootstrap.rb](test/support/check_bootstrap.rb)
- [test/test_helper.rb](test/test_helper.rb)

### 5.1.2 · Build account examples

Share local users and sign-in helpers across the request tests.

- [test/support/account_examples.rb](test/support/account_examples.rb)

### 5.1.3 · Verify the historical schema

Test the expected catalog and rejection of incompatible databases.

- [test/integration/legacy_schema_test.rb](test/integration/legacy_schema_test.rb)

## 5.2 · Adapt model, helper and library tests

### 5.2.1 · Exercise helpers and libraries

Check formatting, logging and time parsing independently of a browser.

- [test/helpers/application_helper_test.rb](test/helpers/application_helper_test.rb)
- [test/libs/date_to_indo_test.rb](test/libs/date_to_indo_test.rb)
- [test/libs/detailed_logger_test.rb](test/libs/detailed_logger_test.rb)
- [test/libs/time_parser_test.rb](test/libs/time_parser_test.rb)

### 5.2.2 · Check accounts and roles

Retain applicable assertions for users, permissions, lookups and notifications.

- [test/models/ability_test.rb](test/models/ability_test.rb)
- [test/models/about_user_test.rb](test/models/about_user_test.rb)
- [test/models/color_test.rb](test/models/color_test.rb)
- [test/models/notification_test.rb](test/models/notification_test.rb)
- [test/models/province_test.rb](test/models/province_test.rb)
- [test/models/referrer_test.rb](test/models/referrer_test.rb)
- [test/models/role_test.rb](test/models/role_test.rb)
- [test/models/status_test.rb](test/models/status_test.rb)
- [test/models/user_notification_test.rb](test/models/user_notification_test.rb)
- [test/models/user_test.rb](test/models/user_test.rb)

### 5.2.3 · Check contest records

Cover contest timing, enrollment, feedback and points.

- [test/models/concerns/contest_attributes_test.rb](test/models/concerns/contest_attributes_test.rb)
- [test/models/contest_test.rb](test/models/contest_test.rb)
- [test/models/feedback_answer_test.rb](test/models/feedback_answer_test.rb)
- [test/models/feedback_question_test.rb](test/models/feedback_question_test.rb)
- [test/models/point_transaction_test.rb](test/models/point_transaction_test.rb)
- [test/models/user_contest_test.rb](test/models/user_contest_test.rb)

### 5.2.4 · Check problems and submissions

Verify relationships and validation rules for answers, pages and marks.

- [test/models/long_problem_test.rb](test/models/long_problem_test.rb)
- [test/models/long_submission_test.rb](test/models/long_submission_test.rb)
- [test/models/short_problem_test.rb](test/models/short_problem_test.rb)
- [test/models/short_submission_test.rb](test/models/short_submission_test.rb)
- [test/models/submission_page_test.rb](test/models/submission_page_test.rb)
- [test/models/temporary_marking_test.rb](test/models/temporary_marking_test.rb)

## 5.3 · Exercise account and authorization boundaries

### 5.3.1 · Test account access and directory visibility

Exercise account transitions, the original clickable directory rows and private field visibility.

- [test/integration/accounts_test.rb](test/integration/accounts_test.rb)
- [test/integration/directory_test.rb](test/integration/directory_test.rb)

### 5.3.2 · Test impersonation

Verify the difference between the acting administrator and the displayed account.

- [test/integration/impersonation_test.rb](test/integration/impersonation_test.rb)

### 5.3.3 · Test permission boundaries

Cover role changes and attempts to mark outside the assigned problem.

- [test/integration/marker_permissions_test.rb](test/integration/marker_permissions_test.rb)
- [test/integration/roles_test.rb](test/integration/roles_test.rb)

## 5.4 · Exercise contest state, grading, files and delivery

### 5.4.1 · Test contest participation

Exercise enrollment, contest timing and answer submission.

- [test/integration/contests_test.rb](test/integration/contests_test.rb)
- [test/integration/submissions_test.rb](test/integration/submissions_test.rb)

### 5.4.2 · Test grading and publication

Check how marks become visible results.

- [test/integration/grading_test.rb](test/integration/grading_test.rb)
- [test/integration/publication_test.rb](test/integration/publication_test.rb)

### 5.4.3 · Test completion and documents

Exercise scheduled work, document generation and end-of-contest actions.

- [test/integration/contest_jobs_test.rb](test/integration/contest_jobs_test.rb)
- [test/integration/documents_test.rb](test/integration/documents_test.rb)
- [test/integration/finishing_test.rb](test/integration/finishing_test.rb)

## 5.5 · Check public pages, maintenance and responsive behavior

### 5.5.1 · Check service and maintenance pages

Verify health and the maintenance preview independently of account access.

- [test/integration/health_test.rb](test/integration/health_test.rb)
- [test/integration/maintenance_test.rb](test/integration/maintenance_test.rb)

### 5.5.2 · Check guest pages

Exercise the landing page and public information routes.

- [test/integration/homepage_test.rb](test/integration/homepage_test.rb)
- [test/integration/information_test.rb](test/integration/information_test.rb)

### 5.5.3 · Check shared interface behavior

Exercise shared navigation and the account and role pages.

- [test/integration/interface_test.rb](test/integration/interface_test.rb)
- [test/integration/step_five_test.rb](test/integration/step_five_test.rb)

## 5.6 · Document setup and historical coverage

### 5.6.1 · Explain setup and review order

Separate the local startup instructions from the numbered review guide.

- [README.md](README.md)
- [REVIEW.md](REVIEW.md)

### 5.6.2 · Record early feature coverage

Document the first shared pages, accounts and roles.

- [docs/step-3-parity.md](docs/step-3-parity.md)
- [docs/step-4-parity.md](docs/step-4-parity.md)
- [docs/step-5-parity.md](docs/step-5-parity.md)

### 5.6.3 · Record contest and parity coverage

Identify the checks for contest flows, the homepage and remaining modules.

- [docs/step-10.5-parity.md](docs/step-10.5-parity.md)
- [docs/step-11-inventory.md](docs/step-11-inventory.md)
- [docs/steps-6-10-parity.md](docs/steps-6-10-parity.md)
