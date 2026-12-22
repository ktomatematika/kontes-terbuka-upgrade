# frozen_string_literal: true

require 'test_helper'

class ShortSubmissionTest < ActiveSupport::TestCase
  test 'short submission associations' do
    assert_equal ShortSubmission.reflect_on_association(:user_contest).macro,
                 :belongs_to,
                 'Short Submission relation is not belongs to user contest.'
    assert_equal ShortSubmission.reflect_on_association(:short_problem).macro,
                 :belongs_to,
                 'Short Submission relation is not has many short problem.'
  end
end
