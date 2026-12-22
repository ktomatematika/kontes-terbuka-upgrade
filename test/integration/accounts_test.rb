# KTOM REVIEW 5.3.1 | Test account access and directory visibility
require 'test_helper'
require_relative '../support/account_examples'

class AccountsTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    Mailgun.deliveries.clear
    host! 'localhost'
  end

  def login(user, password: 'test-password', **options)
    post login_users_path, params: { username: user.username, password: password }.merge(options)
  end

  def forgot(user)
    post forgot_users_path, params: { email: user.email }
  end

  test 'original registration, verification, profile, logout and sign in by email' do
    get root_path
    assert_response :ok
    assert_select 'header.teaser'
    get register_users_path
    assert_redirected_to sign_users_path(anchor: 'register')
    get login_users_path
    assert_redirected_to sign_users_path(anchor: 'login')
    follow_redirect!
    assert_response :ok
    assert_select '#login form'
    assert_select '#register form'
    assert_select '#forgot form'
    assert_select 'input[type=password][value]', count: 0
    [privacy_path, terms_path, contact_path].each { |path| get path; assert_response :ok }
    assert_difference('User.count') do
      post users_path, params: { user: registration.merge(enabled: true, tries: 99, role_ids: [1]), recaptcha: 'local' }
    end
    user = User.find_by!(username: 'peserta01')
    refute user.enabled?
    assert_equal 0, user.tries
    assert_empty user.roles
    assert_equal 1, Mailgun.deliveries.size
    assert_equal user.email, Mailgun.deliveries.first[:to]
    assert_includes Mailgun.deliveries.first[:text], '8 jam'
    login(user)
    assert_nil cookies[:auth_token]
    path = latest_path
    get path
    assert_redirected_to login_users_path
    assert user.reload.enabled?
    assert_nil user.verification
    assert_equal 7, user.user_notifications.distinct.count(:token)
    get path
    assert_redirected_to sign_users_path
    assert_equal 7, user.user_notifications.count
    login(user, username: user.username.upcase)
    assert_redirected_to root_path
    assert_equal user.reload.auth_token, cookies[:auth_token]
    assert_match(/httponly/i, response.headers['Set-Cookie'].to_s)
    get user_path(user)
    assert_response :ok
    assert_select '#essential-data[data-timezone=WITA]'
    assert_includes response.body, user.email
    token = user.auth_token
    delete logout_users_path
    refute_equal token, user.reload.auth_token
    get user_path(user)
    assert_response :redirect
    login(user, username: user.email, remember_me: '1', redirect: edit_user_path(user))
    assert_redirected_to edit_user_path(user)
    assert_match(/expires=/i, response.headers['Set-Cookie'].to_s)
    follow_redirect!
    assert_response :ok
  end

  test 'registration rejects invalid input, duplicate usernames and failed local checks' do
    user = member
    assert_no_difference('User.count') do
      post users_path, params: { user: registration('Second01') }
      assert_response 422
      post users_path, params: { user: registration, recaptcha: 'local' }
      assert_response 422
      assert_select 'input[type=password][value]', count: 0
    end
    assert_empty Mailgun.deliveries
    [{ username: user.username.upcase }, { email: user.email }].each do |fields|
      post check_users_path, params: fields
      assert_equal 'false', response.body
    end
    post check_users_path, params: { username: 'Second01' }
    assert_equal 'true', response.body
  end

  test 'wrong password threshold, stale links and successful reset' do
    user = member
    user.update!(tries: 8)
    login(user, password: 'incorrect')
    assert_equal 9, user.reload.tries
    assert_empty Mailgun.deliveries
    login(user, password: 'incorrect')
    assert_equal 10, user.reload.tries
    first = latest_path
    login(user)
    assert_nil cookies[:auth_token]
    assert_equal 1, Mailgun.deliveries.size
    get verify_users_path(verification: user.verification)
    assert_redirected_to sign_users_path
    forgot(user)
    path = latest_path
    refute_equal first, path
    get first
    assert_redirected_to sign_users_path
    get path
    assert_response :ok
    assert_select 'form[action=?]', path
    post path, params: { new_password: 'changed', confirm_new_password: 'wrong' }
    assert_response 422
    post path, params: { new_password: 'changed', confirm_new_password: 'changed' }
    assert_redirected_to login_users_path
    assert_equal 0, user.reload.tries
    assert_nil user.verification
    refute user.authenticate('test-password')
    post path, params: { new_password: 'another', confirm_new_password: 'another' }
    assert_redirected_to sign_users_path
    login(user, password: 'changed')
    assert_equal user.reload.auth_token, cookies[:auth_token]
  end

  test 'expired or wrong-purpose links cannot be used' do
    travel_to(Time.utc(2026, 2, 1)) do
      user = User.create!(registration)
      forgot(user)
      post forgot_users_path, params: { email: 'missing@example.invalid' }
      assert_empty Mailgun.deliveries
      get reset_password_users_path(verification: user.verification)
      assert_redirected_to sign_users_path
      travel 8.hours
      get verify_users_path(verification: user.verification)
      refute user.reload.enabled?
      active = member('Second02')
      login(active)
      forgot(active)
      get user_path(active)
      assert_response :redirect
      login(active)
      assert_redirected_to sign_users_path(anchor: 'login')
      travel 61.minutes
      get latest_path
      assert_redirected_to sign_users_path
    end
  end

  test 'own profile edit, referrer, password change and protected fields' do
    user = member
    login(user, redirect: 'https://example.invalid/')
    assert_redirected_to root_path
    original = user.reload.auth_token
    patch user_path(user), params: { user: { school: 'Baru', timezone: 'WIT', color_id: Color.find_by!(name: 'Biru').id,
                                           email: 'other@example.invalid', username: 'changed', enabled: false, tries: 8,
                                           auth_token: 'forged', verification: 'forged', role_ids: [1] } }
    assert_redirected_to user_path(user)
    follow_redirect!
    assert_select '#essential-data[data-color=Biru][data-timezone=WIT]'
    assert_equal 'Baru', user.reload.school
    assert_equal 'peserta01', user.username
    assert_equal registration[:email], user.email
    assert user.enabled?
    assert_nil user.verification
    assert_equal 0, user.tries
    assert_equal original, user.auth_token
    assert_empty user.roles
    patch referrer_update_user_path(user), params: { user: { referrer_id: Referrer.find_by!(name: 'Guru sekolah').id } }
    assert_equal 'Guru sekolah', user.reload.referrer.name
    get change_password_user_path(user)
    assert_response :ok
    fields = { old_password: 'wrong', new_password: 'changed', confirm_new_password: 'changed' }
    post change_password_user_path(user), params: fields
    assert_response 422
    post change_password_user_path(user), params: fields.merge(old_password: 'test-password')
    assert_redirected_to user_path(user)
    assert user.reload.authenticate('changed')
    refute_equal original, user.auth_token
    assert_equal user.auth_token, cookies[:auth_token]
  end

  test 'guests require login and peers have limited read-only access' do
    owner = member
    other = member('Other001')
    actions = [[:get, user_path(owner)], [:get, edit_user_path(owner)], [:patch, user_path(owner)],
               [:get, change_password_user_path(owner)], [:post, change_password_user_path(owner)],
               [:patch, referrer_update_user_path(owner)]]
    actions.each do |verb, path|
      public_send(verb, path)
      assert_response :redirect
    end
    login(other)
    get user_path(owner)
    assert_response :ok
    assert_includes response.body, owner.school
    refute_includes response.body, owner.email
    refute_includes response.body, owner.fullname
    assert_select 'a[href=?]', edit_user_path(owner), count: 0
    assert_select 'a[href=?]', change_password_user_path(owner), count: 0
    actions.drop(1).each do |verb, path|
      public_send(verb, path)
      assert_response :not_found
      refute_includes response.body, owner.email
    end
    assert_equal registration[:school], owner.reload.school
  end

  test 'path secrets are filtered and CSRF is enforced when enabled' do
    request = ActionDispatch::TestRequest.create('PATH_INFO' => '/users/verify/synthetic-secret')
    refute_includes request.filtered_path, 'synthetic-secret'
    previous = ApplicationController.allow_forgery_protection
    ApplicationController.allow_forgery_protection = true
    get sign_users_path
    assert_response :ok
    assert_equal 'strict-origin', response.headers['Referrer-Policy']
    token = Nokogiri::HTML(response.body).css('#login input[name="authenticity_token"]').first['value']
    post login_users_path, params: { authenticity_token: token }, headers: { 'Origin' => 'http://localhost' }
    assert_redirected_to sign_users_path(anchor: 'login')
    post login_users_path, params: { authenticity_token: token }, headers: { 'Origin' => 'null' }
    assert_response 422
    post login_users_path, params: { username: 'missing', password: 'synthetic' }
    assert_response 422
  ensure
    ApplicationController.allow_forgery_protection = previous
  end
end
