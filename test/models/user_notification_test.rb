# frozen_string_literal: true

require 'test_helper'

class UserNotificationTest < ActiveSupport::TestCase
  test 'user notification associations' do
    assert_equal UserNotification.reflect_on_association(:notification).macro,
                 :belongs_to,
                 'userNotification relation is not belongs to notifications.'
    assert_equal UserNotification.reflect_on_association(:user).macro,
                 :belongs_to,
                 'userNotification relation is not belongs to user.'
  end
end
