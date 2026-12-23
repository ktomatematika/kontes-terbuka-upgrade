# frozen_string_literal: true

# KTOM REVIEW 5.1.1 | Isolate the test environment
ENV['RAILS_ENV'] = 'test'

require File.expand_path('../config/environment', __dir__)
require 'rails/test_help'

# Keep request limits effective within each example without sharing login counters.
class ActionDispatch::IntegrationTest
  setup { Rails.cache.clear }
end
