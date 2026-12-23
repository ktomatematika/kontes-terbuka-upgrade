# KTOM REVIEW 5.4.3 | Test completion and documents
require 'test_helper'
require_relative '../support/account_examples'

class FinishingTest < ActionDispatch::IntegrationTest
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

  test 'routes' do
    @c = @contest
    assert_equal new_contest_feedback_answers_path(@c),
                 "/contests/#{@c.to_param}/feedback-answers/new"
    assert_equal contest_feedback_answers_path(@c),
                 "/contests/#{@c.to_param}/feedback-answers"
  end

  test 'participant feedback and cutoff' do
    login(@user)
    path = contest_feedback_answers_path(@contest)
    get path + '/new'
    assert_response :forbidden
    publish
    get path + '/new'
    assert_response :success
    2.times { post path, params: { feedback_answer: { @question.id => 'baik' } } }
    assert_equal ['baik'], @entry.feedback_answers.pluck(:answer)
    assert @entry.full_feedback?
    get path
    assert_response :forbidden
    travel_to @contest.feedback_time
    post path, params: { feedback_answer: { @question.id => 'late' } }
    assert_response :forbidden
    assert_equal 'baik', @entry.feedback_answers.first.answer
  end

  test 'question management, anonymous export, summary and points' do
    organizer
    get admin_contest_path(@contest)
    assert_response :success
    q = @contest.feedback_questions.create!(question: 'Q')
    get edit_contest_feedback_question_path(@contest, q)
    assert_response :success
    patch contest_feedback_question_path(@contest, q), params: { feedback_question: { question: 'Test' } }
    assert_equal 'Test', q.reload.question
    delete contest_feedback_question_path(@contest, q)
    assert_empty @contest.feedback_questions.reload
    publish
    @entry.feedback_answers.create!(feedback_question: @question, answer: '=1+2')
    get contest_feedback_answers_path(@contest, format: :csv)
    assert_includes response.body, "'=1+2"
    assert_not_includes response.body, @user.username
    assert_equal [["Bagaimana?"], ["'=1+2"]], CSV.parse(response.body)
    get download_certificates_data_contest_user_contests_path(@contest, format: :csv)
    assert_includes response.body, @user.username
    assert_equal @user.username, CSV.parse(response.body).fetch(2).first
    get summary_contest_path(@contest)
    assert_response :success
    2.times { @contest.award_points }
    assert_equal 5, @user.point
  end

  test 'admin removes unused account but preserves contest history' do
    organizer
    other = member('Unused11')
    other.add_role(:veteran)
    delete user_path(other)
    refute User.exists?(other.id)
    delete user_path(@user)
    assert_response :conflict
    assert User.exists?(@user.id)
    get admin_path
    assert_response :success
  end

  test 'referrer reset requires an administrator and only clears Lainnya' do
    other = member('Another11')
    other.update!(referrer: Referrer.find_by!(name: 'Lainnya'))
    login(@user)
    delete reset_referrers_path
    assert_response :forbidden
    assert_equal 'Lainnya', other.reload.referrer.name
    delete logout_users_path
    organizer
    delete reset_referrers_path
    assert_redirected_to admin_path
    assert_nil other.reload.referrer
    assert_equal 'Teman', @user.reload.referrer.name
  end

  test 'foreign feedback rolls back and nonparticipants cannot respond' do
    publish
    other = @contest.dup
    other.update!(name: 'Other', result_released: false)
    foreign = other.feedback_questions.create!(question: 'Other?')
    login(@user)
    path = contest_feedback_answers_path(@contest)
    post path, params: { feedback_answer: { @question.id => 'ok', foreign.id => 'wrong' } }
    assert_response :not_found
    assert_empty @entry.feedback_answers
    delete logout_users_path
    login(member('Outside11'))
    get path + '/new'
    assert_response :forbidden
  end

  test 'participants cannot download certificate data or clear problems' do
    login(@user)
    get download_certificates_data_contest_user_contests_path(@contest, format: :csv)
    assert_response :forbidden
    delete contest_long_problems_path(@contest)
    assert_response :forbidden
    delete contest_short_problems_path(@contest)
    assert_response :forbidden
    assert @contest.long_problems.exists?(@problem.id)
  end

  test 'copy and remove questions and protect active problems' do
    organizer
    other = @contest.dup
    other.update!(name: 'Other', start_time: 30.minutes.from_now)
    other.feedback_questions.create!(question: 'A')
    2.times { post copy_contest_feedback_questions_path(@contest), params: { other_contest_id: other.id } }
    assert_equal ['A'], @contest.feedback_questions.pluck(:question)
    delete contest_feedback_questions_path(@contest)
    assert_empty @contest.feedback_questions
    delete contest_long_problems_path(@contest)
    assert_response :conflict
    other.long_problems.create!(problem_no: 1, statement: 'Question')
    # KTOM REVIEW 5.4.3 | Preserve both problem display modes
    get admin_contest_path(other)
    assert_select 'a', text: 'Prettify', count: 2
    assert_select 'td.text-justify:not(.latex)', text: 'Question'
    get admin_contest_path(other, lp: true, sp: true)
    assert_select 'a', text: 'Uglify', count: 2
    assert_select 'td.text-justify.latex', text: 'Question'
    delete contest_long_problems_path(other)
    assert_empty other.long_problems.reload
    other.short_problems.create!(problem_no: 1, statement: 'Question', answer: '5')
    delete contest_short_problems_path(other)
    assert_empty other.short_problems.reload
  end

  test 'history shares awards only after publication and limits scores to authorized viewers' do
    login(member('Reader11'))
    get user_path(@user)
    assert_select '#contest-history tbody tr', count: 0
    publish
    get user_path(@user)
    assert_select '#contest-history td', 'Perak'
    assert_select '#contest-history td', count: 2
    assert_select '#point-history', count: 0
    delete logout_users_path
    login(@user)
    get user_path(@user)
    assert_select '#contest-history td', '5/7'
    assert_select '#point-history'
  end

  test 'manual upload form is restricted and never overwrites answers' do
    login(@user)
    get new_long_submission_path
    assert_response :forbidden
    delete logout_users_path
    organizer
    get new_long_submission_path, params: { contest_id: @contest.id, username: @user.username, problem_no: 1 }
    assert_response :success
    assert_select 'input[name=manual]', count: 0
    @contest.long_problems.create!(problem_no: 2, statement: 'Second')
    get new_long_submission_path, params: { contest_id: @contest.id, username: @user.username, problem_no: 2 }
    assert_select 'input[name=manual]', count: 1
  end
end
