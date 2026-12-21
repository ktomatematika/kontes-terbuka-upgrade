# frozen_string_literal: true

require 'logger'
require Rails.root.join('lib/detailed_logger.rb')
Ajat = DetailedLogger.new($stdout)
