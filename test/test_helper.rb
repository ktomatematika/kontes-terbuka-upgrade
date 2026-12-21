ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "rails/test_help"

# Keep request limits effective within each example without sharing login counters.
class ActionDispatch::IntegrationTest
  setup { Rails.cache.clear }
end
