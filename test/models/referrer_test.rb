# frozen_string_literal: true

# == Schema Information
#
# Table name: referrers
#
#  id         :integer          not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_referrers_on_name  (name) UNIQUE
#
require 'test_helper'

class ReferrerTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'referrer associations' do
    assert_equal Referrer.reflect_on_association(:users).macro,
                 :has_many,
                 'Referrer relation is not has many users.'
  end

  test 'referrer to string' do
    # KTOM REVIEW 5.2.2
    assert_equal Referrer.new(name: 'coba').to_s, 'coba',
                 'Referrer to string is not equal to its name.'
  end
end
