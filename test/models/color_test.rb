# frozen_string_literal: true

# == Schema Information
#
# Table name: colors
#
#  id         :integer          not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_colors_on_name  (name) UNIQUE
#
require 'test_helper'

class ColorTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'color associations' do
    assert_equal Color.reflect_on_association(:users).macro,
                 :has_many,
                 'Color relation is not has many users.'
  end

  test 'color to string' do
    # KTOM REVIEW 5.2.2
    assert_equal Color.new(name: 'coba').to_s, 'coba',
                 'Color to string is not equal to its name.'
  end
end
