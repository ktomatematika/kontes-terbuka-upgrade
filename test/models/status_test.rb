# frozen_string_literal: true

require 'test_helper'

class StatusTest < ActiveSupport::TestCase
  test 'status associations' do
    assert_equal Status.reflect_on_association(:users).macro,
                 :has_many,
                 'Status relation is not has many users.'
  end

  test 'status to string' do
    assert_equal Status.new(name: 'coba').to_s, 'coba',
                 'Status to string is not equal to its name.'
  end
end
