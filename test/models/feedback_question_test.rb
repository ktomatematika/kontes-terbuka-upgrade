# frozen_string_literal: true

# == Schema Information
#
# Table name: feedback_questions
#
#  id         :integer          not null, primary key
#  question   :text
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  contest_id :integer          not null
#
# Indexes
#
#  index_feedback_questions_on_contest_id  (contest_id)
#
# Foreign Keys
#
#  fk_rails_...  (contest_id => contests.id) ON DELETE => cascade
#
require 'test_helper'

class FeedbackQuestionTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.3 | Check contest records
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
    # KTOM REVIEW 5.2.3
    assert_equal FeedbackQuestion.new(question: 'Aku abcd').to_s,
                 'Aku abcd',
                 'Feedback question to string is not equal to its question.'
  end
end
