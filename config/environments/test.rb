# frozen_string_literal: true

Rails.application.configure do
  # Settings specified here will take precedence over those
  # in config/application.rb.

  # KTOM REVIEW 2.1.5 | Separate development and test settings
  # The test environment is used exclusively to run your application's
  # test suite. You never need to work with it otherwise. Remember that
  # your test database is "scratch space" for the test suite and is wiped
  # and recreated between test runs. Don't rely on the data there!
  config.cache_store = :memory_store
  # Avoid logging SQL binds containing credentials or account tokens.
  config.log_level = :info
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = true

  # Disable request forgery protection in test environment.
  config.action_controller.allow_forgery_protection = false

  # KTOM REVIEW 2.1.5
  # Print deprecation notices to the stderr.
  config.active_support.deprecation = :stderr
end
