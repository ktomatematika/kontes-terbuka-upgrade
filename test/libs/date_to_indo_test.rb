# KTOM REVIEW 5.2.1 | Exercise helpers and libraries
require "test_helper"

class DateToIndoTest < ActiveSupport::TestCase
  test "Indonesian dates follow the local timezone across midnight" do
    instant = Time.utc(2026, 1, 31, 16, 15)
    assert_equal "Sabtu, 31 Januari 2026 jam 23:15 WIB", instant.in_time_zone("Asia/Jakarta").to_indo
    assert_equal "Minggu, 1 Februari 2026 jam 00:15 WITA", instant.in_time_zone("Asia/Makassar").to_indo
    assert_equal "Minggu, 1 Februari 2026 jam 01:15 WIT", instant.in_time_zone("Asia/Jayapura").to_indo
  end

  test "display valid local contest hours and minutes" do
    time = Time.find_zone!("Asia/Jakarta").local(2026, 8, 17, 9, 5)
    assert_equal "Senin, 17 Agustus 2026 jam 09:05 WIB", time.to_indo
  end
end
