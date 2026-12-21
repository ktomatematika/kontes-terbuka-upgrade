require 'test_helper'
require_relative '../support/account_examples'

class UserTest < ActiveSupport::TestCase
  include AccountExamples

  test 'original bcrypt record authenticates without rehashing on profile edits' do
    user = member
    salt = '$2a$04$VNRVAsr52jwr13DAlLWG9e'
    digest = '$2a$04$VNRVAsr52jwr13DAlLWG9eP8gBB8OQOVRoRhs7ir7Q1i4BxmwAMMa'
    user.update_columns(salt: salt, hashed_password: digest)
    assert user.reload.authenticate('legacy-login')
    refute user.authenticate('wrong')
    user.update!(school: 'Sekolah Baru')
    assert_equal [digest, salt], [user.reload.hashed_password, user.salt]
    assert_equal user, User.get_user('PEserTA01')
    assert_equal user, User.get_user(user.email)
    assert_nil User.get_user('%')
  end

  test 'create preserves defaults, province timezone and veteran checkbox' do
    user = User.create!(registration.merge(osn: '1', referrer_id: nil))
    assert_equal 'peserta01', user.username
    assert_equal 'WITA', user.timezone
    assert_equal 1, user.color_id
    assert_equal 0, user.tries
    refute user.enabled?
    assert_nil user.password
    assert_nil user.password_confirmation
    assert_predicate user.auth_token, :present?
    assert_predicate user.verification, :present?
    assert_equal ['veteran'], user.roles.pluck(:name)
    assert_equal "#{user.id}-peserta01", user.to_param
    user.update_columns(province_id: nil, status_id: nil)
    assert user.reload.update(school: 'Updated')
  end

  test 'validate original constraints before attempting an insert' do
    base = registration
    [{ username: 'short' }, { username: 'a' * 21 }, { username: 'foo_bar' },
     { email: 'invalid' }, { fullname: '' }, { school: '' }, { terms_of_service: '0' },
     { terms_of_service: nil }, { password: 'short', password_confirmation: 'short' },
     { password_confirmation: nil }, { password_confirmation: 'mismatch' },
     { province_id: nil }, { status_id: -1 }, { color_id: -1 }, { referrer_id: -1 }].each do |bad|
      refute User.new(base.merge(bad)).valid?, bad.keys.inspect
    end
    user = member
    duplicate = User.new(base)
    refute duplicate.valid?
    assert duplicate.errors.key?(:username)
    assert duplicate.errors.key?(:email)
    refute user.update(timezone: 'invalid', tries: -1)
    assert user.errors.key?(:tries)
    assert user.errors.key?(:timezone)
  end

  test 'expiry cleanup skips active accounts and deletes only expired pending accounts' do
    pending = User.create!(registration)
    active = member('Peserta02')
    travel_to(pending.created_at + 7.hours) { pending.destroy_if_unverified }
    assert User.exists?(pending.id)
    travel_to(pending.created_at + 9.hours) do
      pending.destroy_if_unverified
      active.destroy_if_unverified
    end
    refute User.exists?(pending.id)
    assert User.exists?(active.id)
  end
end
