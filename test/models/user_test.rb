# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id              :integer          not null, primary key
#  username        :string           not null
#  email           :string           not null
#  hashed_password :string           not null
#  fullname        :string           not null
#  school          :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  salt            :string           not null
#  auth_token      :string           not null
#  province_id     :integer
#  status_id       :integer
#  color_id        :integer          default(1), not null
#  timezone        :string           default("WIB"), not null
#  verification    :string
#  enabled         :boolean          default(FALSE), not null
#  tries           :integer          default(0), not null
#  referrer_id     :integer
#
# Indexes
#
#  index_users_on_auth_token    (auth_token) UNIQUE
#  index_users_on_color_id      (color_id)
#  index_users_on_email         (email) UNIQUE
#  index_users_on_province_id   (province_id)
#  index_users_on_referrer_id   (referrer_id)
#  index_users_on_status_id     (status_id)
#  index_users_on_username      (username) UNIQUE
#  index_users_on_username_gin  (username) USING gin
#  index_users_on_verification  (verification) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (color_id => colors.id) ON DELETE => nullify
#  fk_rails_...  (province_id => provinces.id) ON DELETE => nullify
#  fk_rails_...  (status_id => statuses.id) ON DELETE => nullify
#
require 'test_helper'
# KTOM REVIEW 5.2.2 | Check accounts and roles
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

  # KTOM REVIEW 5.2.2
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

  # KTOM REVIEW 5.2.2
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

  # KTOM REVIEW 5.2.2
  test 'expiry cleanup skips active accounts and deletes only expired pending accounts' do
    pending = User.create!(registration)
    active = member('Peserta02')
    travel_to(pending.created_at + 7.hours) { pending.destroy_if_unverified }
    assert User.exists?(pending.id)
    travel_to(pending.created_at + 9.hours) do
      pending.destroy_if_unverified
      active.destroy_if_unverified
    end
    # KTOM REVIEW 5.2.2
    refute User.exists?(pending.id)
    assert User.exists?(active.id)
  end
end
