# frozen_string_literal: true

require 'test_helper'

class FeedbackAnswerTest < ActiveSupport::TestCase
  test 'feedback question associations' do
    assert_equal FeedbackAnswer.reflect_on_association(:feedback_question)
                               .macro,
                 :belongs_to,
                 'Feedback Answer is not belongs to feedback questions.'
    assert_equal FeedbackAnswer.reflect_on_association(:user_contest).macro,
                 :belongs_to,
                 'Feedback Answer is not belongs to user contest.'
  end

  test 'feedback answer to string' do
    assert_equal FeedbackAnswer.new(answer: 'Aku abcd').to_s, 'Aku abcd',
                 'Feedback answer to string is not equal to its answer.'
  end
end
