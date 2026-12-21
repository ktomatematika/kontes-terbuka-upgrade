require 'test_helper'
require_relative '../support/account_examples'

class AbilityTest < ActiveSupport::TestCase
  include AccountExamples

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
