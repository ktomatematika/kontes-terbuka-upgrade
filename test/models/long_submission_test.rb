# frozen_string_literal: true

require 'test_helper'

class LongSubmissionTest < ActiveSupport::TestCase
  test 'long submission associations' do
    assert_equal LongSubmission.reflect_on_association(:user_contest).macro,
                 :belongs_to,
                 'Long Submission relation is not belongs to user contests.'
    assert_equal LongSubmission.reflect_on_association(:long_problem).macro,
                 :belongs_to,
                 'Long Submission relation is not belongs to long problem.'
    assert_equal LongSubmission.reflect_on_association(:submission_pages).macro,
                 :has_many,
                 'Long Submission relation is not has many submission pages.'
    assert_equal LongSubmission.reflect_on_association(:temporary_markings)
                               .macro,
                 :has_many,
                 'Long Submission relation is not has many temporary markings.'
  end
end
