# KTOM REVIEW 5.4.2 | Test grading and publication
require 'test_helper'
require_relative '../support/account_examples'

class PublicationTest < ActionDispatch::IntegrationTest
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

  test 'legacy score columns, veteran exclusions and feedback completion' do
    other = @contest.user_contests.create!(user: member('Second01'))
    @user.add_role(:veteran)
    assert_equal 5, @contest.results.find(@entry.id)["problem_no_#{@problem.id}"]
    assert_nil @contest.results.find(other.id)["problem_no_#{@problem.id}"]
    assert_equal [1, 0, 0, 0, 0, 0, 0, 0], @contest.array_of_scores
    first, second = %w[First Second].map { |q| @contest.feedback_questions.create!(question: q) }
    @entry.feedback_answers.create!(feedback_question: second, answer: 'B')
    assert_equal [[nil, 'B']], @contest.feedback_answers_matrix
    assert_empty @contest.full_feedback_user_contests
    @entry.feedback_answers.create!(feedback_question: first, answer: 'A')
    assert_equal [['A', 'B']], @contest.reload.feedback_answers_matrix
    assert_equal [@entry.id], @contest.full_feedback_user_contests.eligible_score.map(&:id)
    assert_equal [other.id], @contest.not_full_feedback_user_contests.ids
    @contest.short_problems.create!(problem_no: 1, statement: 'Test', answer: '3')
    assert_equal 8, @contest.max_score
  end

  test 'ties use competition rank, cutoffs include equality, filtered ranks stay global' do
    [7, 7, 3, 0].each_with_index do |score, index|
      entry = @contest.user_contests.create!(user: member("Other0#{index}"))
      entry.long_submissions.create!(long_problem: @problem, score: score)
    end
    rows = @contest.results
    assert_equal [1, 1, 3, 4, 5], rows.map(&:rank)
    assert_equal ['Emas', 'Emas', 'Perak', 'Perunggu', ''], rows.map(&:award)
    assert_equal 3, @contest.results.find(@entry.id).rank
    assert_equal 7, @contest.max_score
  end

  test 'publication requires an ended contest and questions and can be withdrawn' do
    post login_users_path, params: { username: @user.username, password: 'test-password' }
    patch contest_path(@contest), params: { contest: { result_released: '1' } }
    assert_response :forbidden
    travel_to @contest.end_time
    refute @contest.update(result_released: true)
    @contest.reload.feedback_questions.create!(question: 'Bagaimana?')
    travel_to @contest.end_time - 1.second
    refute @contest.update(result_released: true)
    travel_to @contest.end_time
    get contest_path(@contest)
    assert_response :success
    assert_select '#own-results', count: 0
    assert_not_includes response.body, 'Komentar pribadi'
    @contest.reload.update!(result_released: true)
    get contest_path(@contest)
    assert_response :success
    assert_select '#own-results', /Komentar pribadi/
    assert_select '.medallists', /Perak/
    assert_select '.same-province', /Perak/
    @contest.update!(result_released: false)
    get contest_path(@contest)
    assert_select '#all-result', count: 0
  end
end
