# frozen_string_literal: true

# == Schema Information
#
# Table name: notifications
#
#  id          :integer          not null, primary key
#  event       :string           not null
#  time_text   :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  description :string           not null
#  seconds     :integer
#
require 'test_helper'

class NotificationTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'notification associations' do
    assert_equal Notification.reflect_on_association(:user_notifications).macro,
                 :has_many,
                 'Notification relation is not has many user notifications.'
  end

  test 'notification to string' do
    # KTOM REVIEW 5.2.2
    assert_equal Notification.new(description: 'coba').to_s, 'coba',
                 'Notification to string is not equal to its description.'
  end
end
