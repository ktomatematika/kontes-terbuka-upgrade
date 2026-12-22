# frozen_string_literal: true

require 'test_helper'

class AboutUserTest < ActiveSupport::TestCase
  test 'about user associations' do
    assert_equal AboutUser.reflect_on_association(:user).macro, :belongs_to,
                 'about user relation is not belongs to user.'
  end
end
