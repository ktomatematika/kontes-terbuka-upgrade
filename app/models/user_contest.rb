# frozen_string_literal: true

# == Schema Information
#
# Table name: user_contests
#
#  id               :integer          not null, primary key
#  user_id          :integer          not null
#  contest_id       :integer          not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  certificate_sent :boolean          default(FALSE), not null
#  end_time         :datetime
#
# Indexes
#
#  index_user_contests_on_user_id_and_contest_id  (user_id,contest_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (contest_id => contests.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
class UserContest < ActiveRecord::Base
  include UserContestScope
  # KTOM REVIEW 3.4.2 | Enroll participants
  # Associations
  belongs_to :user
  belongs_to :contest

  has_many :short_submissions
  has_many :short_problems, through: :short_submissions

  has_many :long_submissions
  has_many :long_problems, through: :long_submissions
  has_many :submission_pages, through: :long_submissions

  has_many :feedback_answers
  has_many :feedback_questions, through: :feedback_answers

  # Callbacks
  before_create :set_timer
  def set_timer
    return if contest.timer.nil?

    # KTOM REVIEW 3.4.2
    self.end_time = Time.zone.now + contest.timer
  end

  # Other methods
  scope(:in_time, lambda {
    joins(:contest)
      .where('(user_contests.end_time IS NULL OR ' \
             'user_contests.end_time >= ?) AND contests.start_time <= ? ' \
             'AND contests.end_time >= ?',
             Time.zone.now, Time.zone.now, Time.zone.now)
  })

  # KTOM REVIEW 3.4.2
  def currently_in_contest?
    contest.currently_in_contest? &&
      (end_time.nil? || end_time >= Time.zone.now)
  end

  CUTOFF_CERTIFICATE = 1

  def full_feedback?
    ids = contest.feedback_questions.ids
    ids.any? && feedback_answers.where(feedback_question_id: ids).count == ids.size
  end

  def contest_points
    # Award points based on award
    medal_points = case award
                   when 'Emas' then 5
                   when 'Perak' then 4
                   when 'Perunggu' then 3
                   else 0
                   end

    ls_points = long_submissions.reduce(0) do |memo, item|
      case item.score
      when nil then memo
      when 0..(item.long_problem.max_score - 1) then memo + 1 # +1 if score not nil
      else memo + 2 # +2 if score is max score
      end
    end

    medal_points + ls_points
  end
end
