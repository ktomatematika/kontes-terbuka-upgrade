# KTOM REVIEW 5.2.1 | Exercise helpers and libraries
require "test_helper"

class DetailedLoggerTest < ActiveSupport::TestCase
  test "the shared logger suppresses test output" do
    assert_instance_of DetailedLogger, Ajat
    output = StringIO.new
    DetailedLogger.new(output).info("synthetic")
    assert_empty output.string
  end

  test "request logging filters credentials" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    keys = %w[password password_confirmation hashed_password auth_token verification salt]
    params = keys.index_with { "synthetic-secret" }.merge("event" => "maintenance")
    result = filter.filter(params)
    keys.each { |key| assert_equal "[FILTERED]", result[key] }
    assert_equal "maintenance", result["event"]
  end
end
