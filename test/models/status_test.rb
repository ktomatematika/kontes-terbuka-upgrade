# frozen_string_literal: true

# == Schema Information
#
# Table name: statuses
#
#  id         :integer          not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_statuses_on_name  (name) UNIQUE
#
require 'test_helper'

class StatusTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'status associations' do
    assert_equal Status.reflect_on_association(:users).macro,
                 :has_many,
                 'Status relation is not has many users.'
  end

  test 'status to string' do
    # KTOM REVIEW 5.2.2
    assert_equal Status.new(name: 'coba').to_s, 'coba',
                 'Status to string is not equal to its name.'
  end
end
