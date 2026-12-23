# KTOM REVIEW 5.4.1 | Test contest participation
require 'test_helper'
require_relative '../support/account_examples'

class SubmissionsTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    @user = member
    @contest = Contest.create!(name: 'Contest', start_time: 1.hour.ago, end_time: 1.hour.from_now,
                               result_time: 2.hours.from_now, feedback_time: 3.hours.from_now)
    @entry = @user.user_contests.create!(contest: @contest)
    @short = @contest.short_problems.create!(problem_no: 1, statement: '$1+1$', answer: '2')
    @long = @contest.long_problems.create!(problem_no: 1, statement: '$x$')
    post login_users_path, params: { username: @user.username, password: 'test-password' }
  end

  test 'short answers survive blank updates, honor windows and strip leading zeros' do
    get contest_path(@contest)
    assert_response :success
    assert_select 'input.answer-input'
    %w[000 002].each do |answer|
      post contest_short_submissions_path(@contest), params: { short_submission: { @short.id => answer } }
      assert_redirected_to contest_path(@contest)
      assert_equal answer.to_i.to_s, @entry.short_submissions.sole.answer
    end
    post contest_short_submissions_path(@contest), params: { short_submission: { @short.id => '' } }
    assert_equal '2', @entry.short_submissions.sole.answer
    @short.update!(end_time: 1.minute.ago)
    post contest_short_submissions_path(@contest), params: { short_submission: { @short.id => '5' } }
    assert_response :forbidden
    assert_equal '2', @entry.short_submissions.sole.answer
  end

  def upload(id = @entry.id, path = Rails.root.join('app/assets/images/logo.png'))
    file = Rack::Test::UploadedFile.new(path, 'image/png')
    post long_problem_long_submissions_path(@long), params: { user_contest_id: id,
      long_submission: { submission_pages_attributes: { '0' => { page_number: 1, submission: file } } } }
  end

  test 'file bytes, duplicate and foreign owner protection, private download and expiry' do
    other = member('Other01').user_contests.create!(contest: @contest)
    upload(other.id)
    assert_response :forbidden
    upload(@entry.id, Rails.root.join('Gemfile'))
    assert_response :unprocessable_entity
    upload
    assert_redirected_to contest_path(@contest)
    submission = @entry.long_submissions.sole
    page = submission.submission_pages.sole
    assert_equal Rails.root.join('app/assets/images/logo.png').binread, page.path.binread
    upload
    assert_response :conflict
    get long_submission_path(submission)
    assert_response :success
    assert response.body.start_with?('PK')
    refute Ability.new(other.user).can?(:download, submission)
    @entry.update!(end_time: 1.minute.ago)
    delete long_submission_path(submission)
    assert_response :forbidden
    @entry.update!(end_time: nil)
    delete long_submission_path(submission)
    assert_redirected_to contest_path(@contest)
    refute LongSubmission.exists?(submission.id)
  ensure
    FileUtils.rm_f(page.path) if page
  end

  test 'problem administration checks permissions and validates bounds' do
    params = { long_problem: { problem_no: 2, statement: 'Solve' } }
    post contest_long_problems_path(@contest), params: params
    assert_response :forbidden
    @user.add_role(:panitia)
    @user.add_role(:problem_admin)
    get admin_contest_path(@contest)
    assert_response :success
    post contest_long_problems_path(@contest), params: params
    assert_redirected_to admin_contest_path(@contest)
    assert_equal 2, @contest.long_problems.count
    get edit_long_problem_path(@long)
    assert_response :success
    patch long_problem_path(@long), params: { long_problem: { end_time: 2.hours.from_now } }
    assert_response :unprocessable_entity
    delete long_problem_path(@long)
    assert_redirected_to admin_contest_path(@contest)
  end
end
