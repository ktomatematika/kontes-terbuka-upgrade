# KTOM REVIEW 5.2.1 | Exercise helpers and libraries
require "test_helper"

class TimeParserTest < ActiveSupport::TestCase
  using TimeParser

  test "the contest timer is a duration, not a time of day" do
    assert_equal 0, "00:00:00".parse_hhmmss.to_i
    assert_equal 3723, "01:02:03".parse_hhmmss.to_i
    assert_equal 90_000, "25:00:00".parse_hhmmss.to_i
    assert_equal 60, "prefix 00:01:00 suffix".parse_hhmmss.to_i
    assert_nil "9:00:00".parse_hhmmss
    assert_nil "invalid".parse_hhmmss
  end
end

class TimeParserScopeTest < ActiveSupport::TestCase
  test "ordinary strings are unaffected" do
    refute_respond_to "01:02:03", :parse_hhmmss
  end
end
