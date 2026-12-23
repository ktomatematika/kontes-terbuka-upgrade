# KTOM REVIEW 5.1.3 | Verify the historical schema
require "test_helper"
require_relative "../../db/legacy/baseline"

class LegacySchemaTest < ActiveSupport::TestCase
  setup do
    @db = ActiveRecord::Base.connection
    @db.execute("SET LOCAL search_path = public")
  end

  test "original catalog and migration history are intact" do
    LegacyBaseline.verify!(@db)
    assert_equal 124, LegacyBaseline::VERSIONS.size
    assert_equal 154, @db.select_values(LegacyBaseline::INVENTORY).size
    assert_equal "test", @db.pool.internal_metadata[:environment]
    assert_equal OpenSSL::Digest::SHA1.hexdigest(LegacyBaseline::SQL), @db.pool.internal_metadata[:schema_sha1]
    assert_equal 1.0, @db.select_value("SELECT similarity('kontes', 'kontes')")
  end

  test "reference seeds are stable and preserve original notification timings" do
    load Rails.root.join("db/seeds.rb")
    snapshot = reference_rows
    LegacySeeds.load!
    assert_equal snapshot, reference_rows
    assert_equal [35, 11, 6, 10, 7], snapshot.values.map(&:length)
    assert_equal "Sistem", LegacySeeds::Color.find(1).name
    assert_equal 1, LegacySeeds::Referrer.where(name: "Lainnya").count
    assert_equal({ "WIB" => 19, "WITA" => 12, "WIT" => 4 }, LegacySeeds::Province.group(:timezone).count)
    assert_equal [86400] * 3, LegacySeeds::Notification.where(time_text: ["3 jam", "6 jam"]).pluck(:seconds)
  end

  test "contest relationships preserve defaults, uniqueness and deletion rules" do
    province = insert(:provinces, name: "Synthetic", timezone: "WIB")
    color = insert(:colors, name: "Synthetic")
    student, other, marker = %w[student other marker].map do |name|
      insert(:users, username: name, email: "#{name}@example.invalid", fullname: name,
             auth_token: "synthetic-#{name}", hashed_password: "disabled", salt: "test",
             school: "Test", province_id: province, color_id: color)
    end
    violates(ActiveRecord::StatementInvalid, PG::CheckViolation) do
      @db.execute("UPDATE users SET username='MixedCase' WHERE id=#{student}")
    end
    start = Time.utc(2026, 1, 1)
    contest = insert(:contests, name: "Practice", start_time: start, end_time: start + 3600,
                     result_time: start + 7200, feedback_time: start + 10800)
    assert_equal [false, 0, 0, 0], @db.select_rows(<<~SQL).first
      SELECT result_released, gold_cutoff, silver_cutoff, bronze_cutoff FROM contests WHERE id=#{contest}
    SQL
    enrollment = insert(:user_contests, user_id: student, contest_id: contest)
    insert(:user_contests, user_id: other, contest_id: contest)
    assert_equal false, @db.select_value("SELECT certificate_sent FROM user_contests WHERE id=#{enrollment}")
    violates(ActiveRecord::InvalidForeignKey, PG::ForeignKeyViolation) do
      insert(:user_contests, user_id: student, contest_id: -1)
    end
    duplicate(:user_contests, user_id: student, contest_id: contest)
    short = insert(:short_problems, contest_id: contest, problem_no: 1, answer: "42")
    long = insert(:long_problems, contest_id: contest, problem_no: 1, statement: "Prove it")
    answer = { user_contest_id: enrollment, short_problem_id: short, answer: "42" }
    submission = { user_contest_id: enrollment, long_problem_id: long }
    short_id = insert(:short_submissions, answer)
    long_id = insert(:long_submissions, submission)
    page = { long_submission_id: long_id, page_number: 1 }
    marking = { long_submission_id: long_id, user_id: marker, mark: 6 }
    page_id = insert(:submission_pages, page)
    mark_id = insert(:temporary_markings, marking)
    duplicate(:short_submissions, answer)
    duplicate(:long_submissions, submission)
    duplicate(:submission_pages, page)
    duplicate(:temporary_markings, marking)

    @db.execute("DELETE FROM provinces WHERE id=#{province}")
    assert_equal 3, @db.select_value("SELECT count(*) FROM users WHERE id IN (#{student},#{other},#{marker}) AND province_id IS NULL")
    @db.execute("DELETE FROM contests WHERE id=#{contest}")
    { user_contests: enrollment, short_problems: short, long_problems: long,
      short_submissions: short_id, long_submissions: long_id,
      submission_pages: page_id, temporary_markings: mark_id }.each do |table, id|
      assert_equal 0, @db.select_value("SELECT count(*) FROM #{table} WHERE id=#{id}"), table.to_s
    end
  end

  private

  def insert(table, attrs)
    now = Time.utc(2026, 1, 1)
    row = attrs.merge(created_at: now, updated_at: now)
    values = row.values.map { |value| @db.quote(value) }
    # select_value can serve an identical INSERT from the Rails query cache.
    sql = "INSERT INTO #{table} (#{row.keys.join(',')}) VALUES (#{values.join(',')}) RETURNING id"
    @db.exec_query(sql).rows.fetch(0).fetch(0)
  end

  def violates(error, cause, &block)
    exception = assert_raises(error) { @db.transaction(requires_new: true, &block) }
    assert_kind_of cause, exception.cause
  end

  def duplicate(table, attrs)
    violates(ActiveRecord::RecordNotUnique, PG::UniqueViolation) { insert(table, attrs) }
  end

  def reference_rows
    %w[provinces statuses colors referrers notifications].to_h do |table|
      [table, @db.select_rows("SELECT * FROM #{table} ORDER BY id")]
    end
  end
end
