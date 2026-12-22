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
class FeedbackQuestion < ActiveRecord::Base
  # KTOM REVIEW 3.6.2 | Maintain feedback questions
  validates :question, presence: true

  # Associations
  belongs_to :contest
  has_many :feedback_answers


  # KTOM REVIEW 3.6.2
  # Display methods
  def to_s
    question
  end
end
