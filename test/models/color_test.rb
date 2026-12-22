# frozen_string_literal: true

require 'test_helper'

class ColorTest < ActiveSupport::TestCase
  test 'color associations' do
    assert_equal Color.reflect_on_association(:users).macro,
                 :has_many,
                 'Color relation is not has many users.'
  end

  test 'color to string' do
    assert_equal Color.new(name: 'coba').to_s, 'coba',
                 'Color to string is not equal to its name.'
  end
end
