# frozen_string_literal: true

# == Schema Information
#
# Table name: about_users
#
#  id                 :integer          not null, primary key
#  user_id            :integer
#  name               :string
#  description        :text
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  image_file_name    :string
#  image_content_type :string
#  image_file_size    :bigint(8)
#  image_updated_at   :datetime
#  is_alumni          :boolean
#
require 'test_helper'

class AboutUserTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'about user associations' do
    assert_equal AboutUser.reflect_on_association(:user).macro, :belongs_to,
                 'about user relation is not belongs to user.'
  end
end
