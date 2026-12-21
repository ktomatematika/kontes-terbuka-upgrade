require 'test_helper'
require_relative '../support/account_examples'

# Test-only bindings for the existing tables until the contest and problem ports.
class Contest < ActiveRecord::Base; end unless defined?(Contest)
class LongProblem < ActiveRecord::Base
  resourcify
end unless defined?(LongProblem)
class LongSubmission < ActiveRecord::Base; end unless defined?(LongSubmission)

class MarkerPermissionsTest < ActionDispatch::IntegrationTest
  include AccountExamples

  def contest(name)
    start = Time.current
    Contest.create!(name: name, start_time: start, end_time: start + 1.hour,
                    result_time: start + 2.hours, feedback_time: start + 3.hours)
  end

  test 'only assigned problems and their submissions and contest scheme are accessible' do
    first = contest('First')
    second = contest('Second')
    assigned, sibling, other = [first, first, second].each_with_index.map do |record, i|
      LongProblem.create!(contest_id: record.id, problem_no: i + 1, statement: 'Synthetic')
    end
    marker = member
    assignment = marker.add_role(:marker, assigned)
    ability = Ability.new(marker.reload)
    assert ability.can?(:download_marking_scheme, first)
    refute ability.can?(:download_marking_scheme, second)
    refute ability.can?(:manage, Role)
    refute ability.can?(:index_full, User)
    [assigned, sibling, other].each do |problem|
      submission = LongSubmission.new(long_problem_id: problem.id)
      %i[download_submissions autofill upload_report mark].each do |action|
        assert_equal problem == assigned, ability.can?(action, problem)
      end
      %i[mark submit_mark].each do |action|
        assert_equal problem == assigned, ability.can?(action, submission)
      end
    end

    admin = member('Admin001')
    admin.add_role(:panitia)
    admin.add_role(:admin)
    post login_users_path, params: { username: admin.username, password: 'test-password' }
    marker.add_role(:veteran)
    [assignment, marker.roles.global.find_by!(name: 'veteran')].each do |role|
      delete role_path(role), params: { user_id: marker.id }
      assert_redirected_to roles_path
    end
    refute marker.reload.global_role?(:veteran)
    assert Ability.new(marker).can?(:mark, assigned)
    marker.remove_role(:marker, assigned)
    refute Ability.new(marker.reload).can?(:mark, assigned)
    refute Ability.new(marker).can?(:download_marking_scheme, first)
  end
end
