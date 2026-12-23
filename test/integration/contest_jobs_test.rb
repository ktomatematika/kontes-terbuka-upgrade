# KTOM REVIEW 5.4.3 | Test completion and documents
require 'test_helper'
require_relative '../support/account_examples'

class ContestJobsTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    travel_to Time.utc(2026, 12, 1)
    @contest = Contest.create!(name: 'Hasil', start_time: 1.hour.ago, end_time: 1.hour.from_now,
                               result_time: 2.hours.from_now, feedback_time: 3.hours.from_now,
                               gold_cutoff: 7, silver_cutoff: 5, bronze_cutoff: 3)
    @problem = @contest.long_problems.create!(problem_no: 1, statement: 'Proof')
    @user = member
    @entry = @contest.user_contests.create!(user: @user)
    @entry.long_submissions.create!(long_problem: @problem, score: 5, feedback: 'Komentar pribadi')
  end

  def login(user)
    post login_users_path, params: { username: user.username, password: 'test-password' }
  end

  def organizer
    admin = member('Admin11')
    admin.add_role(:panitia)
    admin.add_role(:admin)
    login(admin)
  end

  def publish
    @question = @contest.feedback_questions.create!(question: 'Bagaimana?')
    travel_to @contest.end_time
    @contest.update!(result_released: true)
  end

  setup do
    @old_root = Rails.configuration.x.ktom_storage
    @root = Pathname(Dir.mktmpdir)
    Rails.configuration.x.ktom_storage = @root
  end

  teardown do
    Rails.configuration.x.ktom_storage = @old_root
    FileUtils.remove_entry(@root) if @root
  end

  def drain
    30.times { return unless ContestJob.run_one }
    flunk 'Worker did not drain'
  end

  def captures
    @root.glob('outbox/*/*.json').map { |path| JSON.parse(path.read) }
  end

  test 'most answers keeps the original review instructions in local mail' do
    @user.add_role(:panitia)
    @user.add_role(:problem_admin)
    @contest.short_problems.create!(problem_no: 1, statement: 'Question', answer: '5')
    @contest.send_most_answers
    message = captures.find { |mail| mail['subject'] == 'Jawaban Terbanyak' }
    assert_equal @user.email, message.fetch('to')
    assert_includes message.fetch('text'), "Berikut ini jawaban terbanyak di kontes ini, mohon dibandingkan dan dicek ulang bila jawaban aslinya beda.\nNo. 1:"
  end

  test 'publication mail, local PDFs, full feedback and duplicate prevention' do
    publish
    @entry.feedback_answers.create!(feedback_question: @question, answer: 'Ya')
    other = @contest.user_contests.create!(user: member('Other11'))
    other.long_submissions.create!(long_problem: @problem, score: 7)
    drain
    assert_empty ContestJob.local.where('attempts > 0').pluck(:last_error)
    assert @contest.results_location.file?
    assert_equal [@user.email, other.user.email].sort, captures.pluck('to').sort
    message = captures.find { |m| m['to'] == @user.email }
    assert_includes message['text'], '/contests/'
    refute_includes message['text'], '#{'
    links = message['text'].scan(%r{http://[^\s]+}).grep(/unsubscribe/)
    assert_equal 2, links.size
    get URI(links.first).request_uri
    assert_equal 6, @user.user_notifications.count
    travel_to @contest.feedback_time
    drain
    assert_empty ContestJob.local.where('attempts > 0').pluck(:last_error)
    assert @entry.reload.certificate_sent?
    refute other.reload.certificate_sent?
    assert_equal 5, @user.point
    pdf = captures.find { |m| m['pdf'] }
    assert_equal @user.email, pdf['to']
    assert Base64.strict_decode64(pdf['pdf']).start_with?('%PDF-')
    ContestJob.enqueue(@contest, 'certificates')
    drain
    assert_equal 3, captures.size
  end

  test 'preferences controlled by owner and unsubscribe token scoped to user' do
    login(@user)
    path = user_user_notifications_path(@user)
    get path
    assert_response :success
    other = member('Other11')
    get user_user_notifications_path(other)
    assert_response :forbidden
    notification = @user.notifications.first
    delete delete_user_user_notifications_path(@user), params: { notification_id: notification.id }
    assert_equal 6, @user.notifications.count
    2.times { post path, params: { notification_id: notification.id } }
    assert_equal 7, @user.notifications.count
    token = @user.user_notifications.first.token
    delete logout_users_path
    get unsubscribe_from_all_notifications_user_user_notifications_path(other, token: token)
    assert_equal 7, other.notifications.count
    2.times { get unsubscribe_from_all_notifications_user_user_notifications_path(@user, token: token) }
    assert_empty @user.notifications
  end

  test 'limited retries, no legacy deserialization, cancellation' do
    legacy = ContestJob.create!(queue: 'contest_1', handler: 'legacy', run_at: 1.minute.ago)
    job = ContestJob.enqueue(@contest, 'unknown')
    3.times do |n|
      assert ContestJob.run_one
      assert_equal n + 1, job.reload.attempts
      refute ContestJob.run_one
      travel 4.minutes
    end
    assert job.reload.failed_at
    assert_equal 0, legacy.reload.attempts
    c = @contest.dup
    c.save!
    queue = ContestJob.where(queue: "ktom-local-v1:#{c.id}")
    assert queue.exists?
    c.destroy!
    refute queue.exists?
  end

  test 'opt out between scheduling and execution suppresses reminders' do
    @contest.update!(start_time: 1.minute.from_now)
    @user.user_notifications.destroy_all
    other = member('Other11')
    travel 1.minute
    drain
    assert_equal [other.email], captures.pluck('to')
    assert_empty ContestJob.local.where('attempts > 0').pluck(:last_error)
  end

  test 'expiry worker leaves verified registrations intact' do
    pending = User.create!(registration('Pending11'))
    activated = User.create!(registration('Enabled11'))
    [pending, activated].each(&:send_verify_email)
    activated.enable
    travel 8.hours
    drain
    refute User.exists?(pending.id)
    assert User.exists?(activated.id)
  end

  test 'contest notification opens the login return path then enrollment' do
    other = member('Visitor11')
    EmailNotifications.new(@contest).contest_started
    message = captures.find { |m| m['to'] == other.email }
    path = URI(message.fetch('text')[%r{http://[^\s]+}]).request_uri
    get path
    assert_redirected_to login_users_path(redirect: path)
    post login_users_path, params: { username: other.username, password: 'test-password', redirect: path }
    assert_redirected_to path
    follow_redirect!
    assert_redirected_to new_contest_user_contest_path(@contest)
    post contest_user_contests_path(@contest)
    assert @contest.user_contests.exists?(user: other)
  end

  test 'legacy points survive retries and contest name changes' do
    publish
    @contest.award_points
    @contest.update!(name: 'Revised')
    @contest.award_points
    assert_equal 5, @user.point
  end

  test 'end tasks remove organizer entries and preserve participant evidence' do
    admin = member('Organizer11')
    admin.add_role(:panitia)
    admin.add_role(:problem_admin)
    @contest.user_contests.create!(user: admin)
    path = @root.join('contest_files', 'problems', @contest.id.to_s, 'soal.pdf')
    FileUtils.mkdir_p(path.dirname)
    FileUtils.cp(Rails.root.join('test/support/a.pdf'), path)
    travel_to @contest.end_time
    drain
    assert_empty ContestJob.local.where('attempts > 0').pluck(:last_error)
    assert_equal [@user.id], @contest.user_contests.pluck(:user_id)
    assert_equal [admin.email], captures.pluck('to')
    assert_equal path.binread, @root.glob('snapshots/*/*/problems/soal.pdf').sole.binread
  end
end
