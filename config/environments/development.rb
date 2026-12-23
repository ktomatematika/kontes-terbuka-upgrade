# frozen_string_literal: true

Rails.application.configure do
  # Settings specified here will take precedence over those in
  # config/application.rb.

  # KTOM REVIEW 2.1.5 | Separate development and test settings
  # Avoid logging SQL binds containing credentials or account tokens.
  config.log_level = :info
  if ENV["RAILS_LOG_TO_STDOUT"] == "1"
    config.logger = ActiveSupport::TaggedLogging.new(ActiveSupport::Logger.new($stdout))
  end
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false
  # KTOM REVIEW 2.1.5
  config.consider_all_requests_local = true
end
