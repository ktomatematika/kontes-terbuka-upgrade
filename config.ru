# frozen_string_literal: true

# This file is used by Rack-based servers to start the application.

# KTOM REVIEW 2.1.4 | Boot the Rails components KTOM uses
require ::File.expand_path('config/environment', __dir__)

run Rails.application
Rails.application.load_server
