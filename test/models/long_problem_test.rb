# frozen_string_literal: true

require 'test_helper'

class LongProblemTest < ActiveSupport::TestCase
  test 'long problem associations' do
    assert_equal LongProblem.reflect_on_association(:contest).macro,
                 :belongs_to,
                 'Long Problem relation is not belongs to contest.'
    assert_equal LongProblem.reflect_on_association(:long_submissions).macro,
                 :has_many,
                 'Long Problem relation is not has many long submissions.'
  end
end
