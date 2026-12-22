# frozen_string_literal: true

require 'test_helper'

class ShortProblemTest < ActiveSupport::TestCase
  test 'short problem associations' do
    assert_equal ShortProblem.reflect_on_association(:contest).macro,
                 :belongs_to,
                 'Short Problem relation is not belongs to contest.'
    assert_equal ShortProblem.reflect_on_association(:short_submissions).macro,
                 :has_many,
                 'Short Problem relation is not has many short submissions.'
  end
end
