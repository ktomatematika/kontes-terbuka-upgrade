# KTOM REVIEW 5.5.1 | Check service and maintenance pages
require "test_helper"

class HealthTest < ActionDispatch::IntegrationTest
  test "health endpoint responds" do
    get "/up"
    assert_response :ok
  end

  test "test database is isolated and responds" do
    prefix = ENV.fetch("KTOM_DB_PREFIX", "kontes_terbuka_upgrade")
    ActiveRecord::Base.connection_pool.with_connection do |connection|
      assert_equal "#{prefix}_test", connection.current_database
      assert_equal 1, connection.select_value("SELECT 1")
    end
  end
end
