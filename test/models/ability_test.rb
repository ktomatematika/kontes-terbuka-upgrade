# KTOM REVIEW 5.2.2 | Check accounts and roles
require 'test_helper'
require_relative '../support/account_examples'

class AbilityTest < ActiveSupport::TestCase
  include AccountExamples

  test 'notification changes require the owner outside impersonation' do
    owner = member
    peer = member('Second01')
    subscription = UserNotification.new(user: owner)
    %i[index create delete].each do |action|
      assert Ability.new(owner).can?(action, subscription)
      refute Ability.new(peer).can?(action, subscription)
      refute Ability.new(owner, impersonating: true).can?(action, subscription)
    end
  end

  test 'only an active owner can manage their profile' do
    owner = member
    peer = member('Second01')
    ability = Ability.new(owner)
    %i[edit update change_password process_change_password referrer_update].each do |action|
      assert ability.can?(action, owner)
      refute ability.can?(action, peer)
      refute Ability.new(nil).can?(action, owner)
    end
    refute ability.can?(:edit_credentials, owner)
    refute ability.can?(:manage, Role)
    owner.verification = 'pending'
    refute Ability.new(owner).can?(:show, owner)
    owner.verification = nil
    owner.enabled = false
    refute Ability.new(owner).can?(:edit, owner)
  end
end
