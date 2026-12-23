# KTOM REVIEW 5.3.1 | Test account access and directory visibility
require 'test_helper'
require_relative '../support/account_examples'

class DirectoryTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    host! 'localhost'
    @reader = member('Reader01')
  end

  def sign_in
    post login_users_path, params: { username: @reader.username, password: 'test-password' }
    assert_redirected_to root_path
  end

  test 'directory requires login and lists only enabled public fields' do
    peer = member('Second01')
    peer.update!(fullname: 'Nama Rahasia')
    pending = User.create!(registration('Hidden01'))
    get users_path
    assert_redirected_to login_users_path(redirect: users_path)
    sign_in
    get users_path
    assert_response :ok
    assert_select 'tr.users-index-row', count: 2
    # KTOM REVIEW 5.3.1 | The original row carries the profile URL
    assert_select 'tr.current td:first-child', text: @reader.username
    assert_select 'tr.users-index-row[data-link=?] td:first-child', user_path(peer), text: peer.username
    [peer.email, peer.fullname, pending.username, @reader.email].each { |value| refute_includes response.body, value }
    get users_path, params: { search: 'rAhAsIa' }
    assert_select 'tr.users-index-row', count: 1
    assert_select 'tr.users-index-row td:first-child', text: peer.username
    get users_path, params: { search: 'nobody' }
    assert_select 'tr.users-index-row', count: 0
    get users_path, params: { search: ['bad'], page: ['bad'] }
    assert_select 'tr.users-index-row', count: 2
    get users_path, params: { hide_disabled: '1' }
    assert_response :forbidden
    get user_path(pending)
    assert_response :not_found
    get user_path(peer, format: :json)
    assert_response :not_acceptable
    refute_includes response.body, peer.email
    get users_path(format: :json)
    assert_response :not_acceptable
  end

  test 'pagination preserves case-insensitive username search, ordering and enabled scope' do
    sign_in
    # Reuse a synthetic bcrypt record to avoid hashing another 51 passwords.
    base = @reader.attributes.except('id')
    User.insert_all!((1..51).map do |n|
      name = format('reader%02d', n + 1)
      base.merge('username' => name, 'email' => "#{name}@example.invalid",
                 'auth_token' => SecureRandom.urlsafe_base64, 'enabled' => n <= 50)
    end)
    get users_path, params: { search: 'READER' }
    assert_response :ok
    assert_select 'tr.users-index-row', count: 50
    assert_select 'tr.users-index-row td:first-child', text: 'reader50'
    assert_select '.pagination a[href*="page=2"][href*="search=READER"]'
    get users_path, params: { search: 'READER', page: 2 }
    assert_select 'tr.users-index-row', count: 1
    assert_select 'tr.users-index-row td:first-child', text: 'reader51'
  end

  test 'global panitia can view private fields but cannot edit peers and revocation takes effect immediately' do
    peer = member('Second01')
    pending = User.create!(registration('Hidden01'))
    sign_in
    @reader.add_role(:panitia)
    get users_path
    assert_response :ok
    assert_includes response.body, peer.email
    assert_includes response.body, peer.fullname
    refute_includes response.body, pending.username
    get user_path(pending)
    assert_response :ok
    assert_includes response.body, pending.email
    get user_path(peer)
    assert_includes response.body, peer.email
    assert_select 'a[href=?]', edit_user_path(peer), count: 0
    patch user_path(peer), params: { user: { school: 'Forbidden' } }
    assert_response :not_found
    assert_equal registration[:school], peer.reload.school
    @reader.remove_role(:panitia)
    get user_path(peer)
    assert_response :ok
    refute_includes response.body, peer.email
    get user_path(pending)
    assert_response :not_found
  end

  test 'scoped staff names do not authorize private fields' do
    role = Role.new(name: 'panitia', resource_type: 'LongProblem', resource_id: 1)
    role.save!(validate: false)
    @reader.roles << role
    sign_in
    get users_path
    assert_response :ok
    refute_includes response.body, @reader.email
    refute Ability.new(@reader.reload).can?(:index_full, User)
  end
end
