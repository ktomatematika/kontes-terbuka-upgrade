Rails.application.configure do
  config.cache_store = :memory_store
  # Avoid logging SQL binds containing credentials or account tokens.
  config.log_level = :info
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = true
  config.action_controller.allow_forgery_protection = false
  config.active_support.deprecation = :stderr
end
