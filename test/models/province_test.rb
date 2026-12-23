# frozen_string_literal: true

# == Schema Information
#
# Table name: provinces
#
#  id         :integer          not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  timezone   :string           not null
#
# Indexes
#
#  index_provinces_on_name  (name) UNIQUE
#
require 'test_helper'

class ProvinceTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.2 | Check accounts and roles
  test 'province associations' do
    assert_equal Province.reflect_on_association(:users).macro,
                 :has_many,
                 'Province relation is not has many users.'
  end

  test 'province to string' do
    # KTOM REVIEW 5.2.2
    assert_equal Province.new(name: 'coba').to_s, 'coba',
                 'Province to string is not equal to its name.'
  end
end
