# KTOM REVIEW 5.4.2 | Test grading and publication
require 'test_helper'
require_relative '../support/account_examples'

class GradingTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    @contest = Contest.create!(name: 'Koreksi', start_time: 1.hour.ago, end_time: 1.hour.from_now,
                               result_time: 2.hours.from_now, feedback_time: 3.hours.from_now)
    @marker = member('Marker01')
    @marker.add_role(:panitia)
    @entry = member.user_contests.create!(contest: @contest)
    @problem, @other = (1..2).map { |i| @contest.long_problems.create!(problem_no: i, statement: 'Solve') }
    @submission, @foreign = [@problem, @other].map { |p| @entry.long_submissions.create!(long_problem: p) }
  end

  def login(user)
    post login_users_path, params: { username: user.username, password: 'test-password' }
  end

  test 'marker assignment, missing username, scoped permissions and removal' do
    manager = member('Manager01')
    manager.add_role(:panitia)
    manager.add_role(:marking_manager)
    login(manager)
    get marker_contest_path(@contest)
    assert_response :success
    post marker_long_problem_path(@problem), params: { username: 'missing' }
    assert_equal 'User tidak ditemukan!', flash[:alert]
    2.times { post marker_long_problem_path(@problem), params: { username: @marker.username } }
    assert_equal 1, User.with_role(:marker, @problem).count
    assert Ability.new(@marker.reload).can?(:mark, @problem)
    delete marker_long_problem_path(@problem), params: { user_id: @marker.id }
    refute Ability.new(@marker.reload).can?(:mark, @problem)
  end

  test 'temporary and final marks remain scoped and valid' do
    @marker.add_role(:marker, @problem)
    login(@marker)
    get marker_contest_path(@contest)
    assert_response :forbidden
    get long_problem_temporary_markings_path(@other)
    assert_response :forbidden
    path = long_problem_temporary_markings_path(@problem)
    get path
    assert_response :success
    post path, params: { marking: { @submission.id => { mark: '6', tags: 'OK' } } }
    assert_equal 6, @submission.temporary_markings.sole.mark
    post path, params: { marking: { @submission.id => { mark: '2' }, @foreign.id => { mark: '1' } } }
    assert_response :forbidden
    assert_equal 6, @submission.temporary_markings.sole.mark
    patch autofill_long_problem_path(@problem)
    assert_equal 6, @submission.reload.score
    @submission.temporary_markings.create!(user: @entry.user, mark: 3)
    @submission.update!(score: 4)
    @problem.autofill
    assert_equal 4, @submission.reload.score
    path = long_problem_long_submissions_path(@problem)
    get path
    assert_response :success
    %w[8 bad -1].each do |score|
      patch path, params: { marking: { @submission.id => { score: score } } }
      assert_response :unprocessable_entity
    end
    patch path, params: { marking: { @foreign.id => { score: '7' } } }
    assert_response :forbidden
    patch path, params: { marking: { @submission.id => { score: '7', comment: 'Good', suggestion: 'proof' } } }
    assert_equal [7, 'Good proof'], [@submission.reload.score, @submission.feedback]
    patch path, params: { marking: { @submission.id => { score: '-' } } }
    assert_nil @submission.reload.score
  end

  test 'independent score sums across several answers and missing work' do
    @submission.update!(score: 5)
    @foreign.update!(score: 6)
    ['2', '4', '', nil].each_with_index do |answer, i|
      problem = @contest.short_problems.create!(statement: 'Q', problem_no: i + 1, answer: '2',
                                                correct_score: 5, wrong_score: -1, empty_score: -2)
      @entry.short_submissions.create!(short_problem: problem, answer: answer) if answer
    end
    row = @contest.user_contests.include_marks.find(@entry.id)
    assert_equal [2, 11, 13], [row.short_mark, row.long_mark, row.total_mark]
    blank = @marker.user_contests.create!(contest: @contest)
    assert_equal 0, UserContest.include_marks.find(blank.id).total_mark
  end
end
