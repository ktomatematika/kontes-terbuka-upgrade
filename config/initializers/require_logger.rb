# frozen_string_literal: true

# KTOM REVIEW 2.4.4 | Filter account details from logs
require 'logger'
require Rails.root.join('lib/detailed_logger.rb')
Ajat = DetailedLogger.new($stdout)
