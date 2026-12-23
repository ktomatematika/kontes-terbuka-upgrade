# KTOM REVIEW 5.3.3 | Test permission boundaries
require 'test_helper'
require_relative '../support/account_examples'

class RolesTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    host! 'localhost'
    @admin = member('Admin001')
    @admin.add_role(:panitia)
    @admin.add_role(:admin)
    @target = member('Target01')
  end

  def login(user = @admin)
    post login_users_path, params: { username: user.username, password: 'test-password' }
    assert_redirected_to root_path
  end

  def grant(name, user = @target)
    post roles_path, params: { username: user.username, role_name: name }
    assert_redirected_to roles_path
    user.reload
  end

  def remove(role, user = @target)
    delete role_path(role), params: { user_id: user.id }
    assert_redirected_to roles_path
    user.reload
  end

  test 'guest, participant, panitia and marking manager cannot manage global roles' do
    get roles_path
    assert_response :redirect
    login(@target)
    [nil, :panitia, :marking_manager, :problem_admin].each do |role|
      @target.add_role(role) if role
      get roles_path
      assert_response :forbidden
      post roles_path, params: { username: @target.username, role_name: 'admin' }
      assert_response :forbidden
      delete role_path(@admin.roles.global.find_by!(name: 'admin')), params: { user_id: @admin.id }
      assert_response :forbidden
      refute @target.reload.global_role?(:admin)
      assert @admin.reload.global_role?(:admin)
    end
    assert Ability.new(@target).can?(:assign_markers, Role)
  end

  test 'first grants, duplicate requests, invalid names and role prerequisites' do
    login
    get roles_path
    assert_response :ok
    assert_select '#role-marking_manager form'
    assert_select '#role-marker', count: 0
    post roles_path, params: { role_name: 'panitia' }
    assert_redirected_to roles_path
    %w[admin marking_manager problem_admin marker unknown].each { |name| grant(name) }
    assert_empty @target.roles
    grant('panitia')
    grant('panitia')
    assert_equal 1, @target.roles.count
    grant('problem_admin')
    assert @target.global_role?(:problem_admin)
    remove(@target.roles.find_by!(name: 'panitia'))
    assert @target.global_role?(:panitia)
    remove(@target.roles.find_by!(name: 'problem_admin'))
    remove(@target.roles.find_by!(name: 'panitia'))
    assert_empty @target.roles
    assert @admin.reload.global_role?(:panitia)
  end

  test 'last active admin is protected and demotion takes effect next request' do
    login
    role = @admin.roles.find_by!(name: 'admin')
    remove(role)
    remove(role, @admin)
    assert @admin.global_role?(:admin)
    grant('panitia')
    grant('admin')
    @target.update!(verification: 'pending-reset')
    remove(role, @admin)
    assert @admin.global_role?(:admin)
    @target.update!(verification: nil)
    remove(role, @admin)
    refute @admin.global_role?(:admin)
    assert @target.reload.global_role?(:admin)
    get roles_path
    assert_response :forbidden
  end

  test 'admin edits rotate credentials without accepting privilege fields' do
    login
    get edit_user_path(@target)
    assert_select '#user_email'
    token = @target.auth_token
    patch user_path(@target), params: { user: { username: @admin.username, email: @admin.email } }
    assert_response 422
    assert_equal token, @target.reload.auth_token
    patch user_path(@target), params: { user: { username: 'Changed01', email: 'new@example.invalid',
      role_ids: @admin.role_ids, enabled: false, tries: 9, auth_token: 'fake', verification: 'fake' } }
    assert_redirected_to user_path(@target.reload)
    assert_equal 'changed01', @target.username
    assert_equal 'new@example.invalid', @target.email
    refute_equal token, @target.auth_token
    refute_equal 'fake', @target.auth_token
    assert_nil @target.verification
    assert @target.enabled?
    assert_empty @target.roles
    assert_equal 0, @target.tries
    delete user_path(@admin)
    assert_response :forbidden
    assert User.exists?(@admin.id)
  end

  test 'admin edits invalidate activation and recovery links without bypassing either state' do
    login
    pending = User.create!(registration('Pending1'))
    old = pending.verification
    patch user_path(pending), params: { user: { email: 'pendingnew@example.invalid' } }
    refute pending.reload.enabled?
    refute_equal old, pending.verification
    get verify_users_path(verification: old)
    refute pending.reload.enabled?
    @target.reset_password
    path = latest_path
    patch user_path(@target), params: { user: { email: 'updated@example.invalid' } }
    assert @target.reload.verification.present?
    refute_equal path, latest_path
    get path
    assert_redirected_to sign_users_path
  end
end
