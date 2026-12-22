# frozen_string_literal: true

require 'test_helper'

class FeedbackQuestionTest < ActiveSupport::TestCase
  test 'feedback question associations' do
    assert_equal FeedbackQuestion.reflect_on_association(:feedback_answers)
                                 .macro,
                 :has_many,
                 'Feedback Question relation is not has many feedback answers.'
    assert_equal FeedbackQuestion.reflect_on_association(:contest).macro,
                 :belongs_to,
                 'Feedback Question relation is not belongs to contest.'
  end

  test 'feedback question to string' do
    assert_equal FeedbackQuestion.new(question: 'Aku abcd').to_s,
                 'Aku abcd',
                 'Feedback question to string is not equal to its question.'
  end
end
