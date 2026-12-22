# frozen_string_literal: true

require 'test_helper'

class ReferrerTest < ActiveSupport::TestCase
  test 'referrer associations' do
    assert_equal Referrer.reflect_on_association(:users).macro,
                 :has_many,
                 'Referrer relation is not has many users.'
  end

  test 'referrer to string' do
    assert_equal Referrer.new(name: 'coba').to_s, 'coba',
                 'Referrer to string is not equal to its name.'
  end
end
