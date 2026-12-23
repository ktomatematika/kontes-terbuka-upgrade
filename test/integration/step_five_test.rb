# KTOM REVIEW 5.5.3 | Check shared interface behavior
require 'test_helper'
require_relative '../support/account_examples'

class StepFiveTest < ActionDispatch::IntegrationTest
  include AccountExamples

  test 'global permissions accumulate only for the documented combinations' do
    user = member
    peer = member('Second01')
    # Full directory, marker assignment, global roles, credentials, impersonation
    expected = {
      veteran:         [false, false, false, false, false],
      panitia:         [true,  false, false, false, false],
      problem_admin:   [true,  false, false, false, false],
      marking_manager: [true,  true,  false, false, false],
      admin:           [true,  true,  true,  true,  true]
    }
    expected.each do |name, permissions|
      user.add_role(name)
      ability = Ability.new(user.reload)
      assert_equal permissions, [ability.can?(:index_full, User), ability.can?(:assign_markers, Role),
                                 ability.can?(:manage, Role), ability.can?(:edit_credentials, peer),
                                 ability.can?(:masq, Application)], name.to_s
    end
    user.roles.delete(user.roles.global.find_by!(name: 'panitia'))
    refute Ability.new(user.reload).can?(:manage, Role)
    refute Ability.new(user).can?(:masq, Application)
  end

  test 'forged membership requests and missing CSRF tokens leave grants and identity unchanged' do
    host! 'localhost'
    admin = member('Admin001')
    admin.add_role(:panitia)
    admin.add_role(:admin)
    peer = member('Second01')
    post login_users_path, params: { username: admin.username, password: 'test-password' }
    role = admin.roles.find_by!(name: 'admin')
    delete role_path(role), params: { user_id: "#{admin.id}abc" }
    assert_redirected_to roles_path
    previous = ApplicationController.allow_forgery_protection
    begin
      ApplicationController.allow_forgery_protection = true
      post roles_path, params: { username: peer.username, role_name: 'panitia' }
      assert_response 422
      delete role_path(role), params: { user_id: admin.id }
      assert_response 422
      post masq_path, params: { username: peer.username }
      assert_response 422
      patch user_path(peer), params: { user: { email: 'changed@example.invalid' } }
      assert_response 422
    ensure
      ApplicationController.allow_forgery_protection = previous
    end
    assert_nil session[:masq_target_id]
    assert admin.reload.global_role?(:admin)
    assert_empty peer.reload.roles
    assert_equal 'second01@example.invalid', peer.email
  end
end
