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
  has_many :short_submissions
  has_many :long_submissions
  belongs_to :user
  belongs_to :contest

  # Callbacks
  before_create :set_timer
  def set_timer
    return if contest.timer.nil?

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

  def currently_in_contest?
    contest.currently_in_contest? &&
      (end_time.nil? || end_time >= Time.zone.now)
  end

end
