# frozen_string_literal: true

# == Schema Information
#
# Table name: user_notifications
#
#  id              :integer          not null, primary key
#  user_id         :integer          not null
#  notification_id :integer          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_user_notifications_on_user_id_and_notification_id  (user_id,notification_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (notification_id => notifications.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
require 'test_helper'

class UserNotificationTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'user notification associations' do
    assert_equal UserNotification.reflect_on_association(:notification).macro,
                 :belongs_to,
                 'userNotification relation is not belongs to notifications.'
    assert_equal UserNotification.reflect_on_association(:user).macro,
                 :belongs_to,
                 'userNotification relation is not belongs to user.'
  end
end
