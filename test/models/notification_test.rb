# frozen_string_literal: true

require 'test_helper'

class NotificationTest < ActiveSupport::TestCase
  test 'notification associations' do
    assert_equal Notification.reflect_on_association(:user_notifications).macro,
                 :has_many,
                 'Notification relation is not has many user notifications.'
  end

  test 'notification to string' do
    assert_equal Notification.new(description: 'coba').to_s, 'coba',
                 'Notification to string is not equal to its description.'
  end
end
