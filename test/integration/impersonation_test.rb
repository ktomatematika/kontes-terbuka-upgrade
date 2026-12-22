# KTOM REVIEW 5.3.2 | Test impersonation
require 'test_helper'
require_relative '../support/account_examples'

class ImpersonationTest < ActionDispatch::IntegrationTest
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

  def start
    login
    post masq_path, params: { username: @target.username }
    assert_redirected_to root_path
    assert_equal @target.id, session[:masq_target_id]
  end

  test 'effective identity controls views and owner actions until explicit exit' do
    start
    get root_path
    assert_redirected_to home_path
    follow_redirect!
    assert_select '#greeting h1', text: "Halo, #{@target}"
    get user_path(@target)
    assert_select '#masq-banner strong', text: 'admin001 sebagai target01'
    assert_select '#masq-banner form[action=?]', masq_path
    assert_select 'a[href=?]', roles_path, count: 0
    assert_select 'a[href=?]', admin_path, count: 0
    assert_select 'a[href=?]', change_password_user_path(@target), count: 0
    get user_path(@admin)
    refute_includes response.body, @admin.email
    patch user_path(@target), params: { user: { school: 'Updated', email: 'wrong@example.invalid' } }
    assert_redirected_to user_path(@target)
    assert_equal 'Updated', @target.reload.school
    assert_equal 'target01@example.invalid', @target.email
    delete masq_path
    assert_redirected_to root_path
    assert_nil session[:masq_target_id]
    get root_path
    assert_redirected_to home_path
    follow_redirect!
    assert_select '#greeting h1', text: "Halo, #{@admin}"
    get admin_path
    assert_select 'form[action=?]', masq_path
    assert_select '#masq-banner', count: 0
  end

  test 'guest and participant cannot forge an admin session or exit' do
    post masq_path, params: { username: @target.username }
    assert_response :redirect
    login(@target)
    get admin_path
    assert_response :forbidden
    post masq_path, params: { username: @admin.username, actor_id: @admin.id, masq_target_id: @admin.id }
    assert_response :forbidden
    delete masq_path
    assert_response :forbidden
    get root_path
    assert_redirected_to home_path
    follow_redirect!
    assert_select '#greeting h1', text: "Halo, #{@target}"
  end

  test 'self, unknown, pending and recovery targets are rejected' do
    login
    @target.reset_password
    pending = User.create!(registration('Pending1'))
    [@admin.username, 'missing', pending.username, @target.username, ['bad']].each do |name|
      post masq_path, params: { username: name }
      assert_redirected_to admin_path
      assert_nil session[:masq_target_id]
    end
  end

  test 'admin targets cannot nest, manage roles or change credentials' do
    @target.add_role(:panitia)
    @target.add_role(:admin)
    start
    get edit_user_path(@target)
    assert_response :ok
    assert_select '#user_email', count: 0
    post masq_path, params: { username: @admin.username }
    assert_response :forbidden
    get admin_path
    assert_response :forbidden
    post roles_path, params: { username: @target.username, role_name: 'veteran' }
    assert_response :forbidden
    refute @target.reload.global_role?(:veteran)
    post forgot_users_path, params: { email: @target.email }
    assert_response :forbidden
    post change_password_user_path(@target), params: { old_password: 'test-password' }
    assert_response :forbidden
    post login_users_path, params: { username: @admin.username, password: 'test-password' }
    assert_response :forbidden
    assert_equal @target.id, session[:masq_target_id]
    assert_nil @target.reload.verification
  end

  test 'logout rotates the real token and leaves the target session alone' do
    start
    old = @admin.reload.auth_token
    token = @target.auth_token
    delete logout_users_path
    assert_nil session[:masq_target_id]
    refute_equal old, @admin.reload.auth_token
    assert_equal token, @target.reload.auth_token
    get user_path(@target)
    assert_response :redirect
  end

  test 'demotion terminates impersonation and restoring the grant does not resume it' do
    start
    @admin.remove_role(:admin)
    get users_path
    assert_response :see_other
    assert_nil session[:masq_target_id]
    @admin.add_role(:admin)
    get root_path
    assert_redirected_to home_path
    follow_redirect!
    assert_select '#greeting h1', text: "Halo, #{@admin}"
  end

  test 'invalid target does not fall back to admin for a pending write' do
    start
    @target.update!(enabled: false)
    patch user_path(@admin), params: { user: { school: 'Forbidden' } }
    assert_response :see_other
    assert_nil session[:masq_target_id]
    assert_equal registration[:school], @admin.reload.school
  end

  test 'stale authentication cookie cannot authorize the stored target' do
    start
    @admin.rotate_auth_token!
    get user_path(@target)
    assert_response :see_other
    assert_nil session[:masq_target_id]
    get root_path
    assert_response :ok
    assert_select 'header.teaser'
  end
end
