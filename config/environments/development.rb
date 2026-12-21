Rails.application.configure do
  # Avoid logging SQL binds containing credentials or account tokens.
  config.log_level = :info
  if ENV["RAILS_LOG_TO_STDOUT"] == "1"
    config.logger = ActiveSupport::TaggedLogging.new(ActiveSupport::Logger.new($stdout))
  end
  config.enable_reloading = true
  config.eager_load = false
  config.consider_all_requests_local = true
end
