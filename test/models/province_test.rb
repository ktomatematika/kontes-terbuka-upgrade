# frozen_string_literal: true

require 'test_helper'

class ProvinceTest < ActiveSupport::TestCase
  test 'province associations' do
    assert_equal Province.reflect_on_association(:users).macro,
                 :has_many,
                 'Province relation is not has many users.'
  end

  test 'province to string' do
    assert_equal Province.new(name: 'coba').to_s, 'coba',
                 'Province to string is not equal to its name.'
  end
end
