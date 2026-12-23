# frozen_string_literal: true

# == Schema Information
#
# Table name: long_problems
#
#  id                  :integer          not null, primary key
#  contest_id          :integer          not null
#  problem_no          :integer          not null
#  statement           :text             not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  report_file_name    :string
#  report_content_type :string
#  report_file_size    :integer
#  report_updated_at   :datetime
#  start_time          :datetime
#  end_time            :datetime
#  max_score           :integer          default(7)
#
# Indexes
#
#  index_long_problems_on_contest_id_and_problem_no  (contest_id,problem_no) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (contest_id => contests.id) ON DELETE => cascade
#
class LongProblem < ActiveRecord::Base
  # KTOM REVIEW 3.5.1 | Edit problems in their contest
  resourcify
  # Attachments
  include PrivateFiles

  include ProblemTimesValidation
  validates :problem_no, uniqueness: { scope: :contest_id }
  validates :statement, presence: true

  # Associations
  belongs_to :contest

  # KTOM REVIEW 3.5.1
  has_many :long_submissions, dependent: :destroy
  has_many :user_contests, through: :long_submissions
  has_many :submission_pages, through: :long_submissions
  has_many :temporary_markings, through: :long_submissions

  validates :max_score, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate do
    if will_save_change_to_problem_no? && persisted? && (long_submissions.exists? || report_file_name.present?)
      errors.add :problem_no, :invalid
    end
  end
  # KTOM REVIEW 3.5.1
  validates :problem_no, numericality: { greater_than_or_equal_to: 1 }

  # Display methods
  def to_s
    "#{contest} no. #{problem_no}"
  end

  # TODO: Refactor several of the methods to concerns.

  # KTOM REVIEW 3.5.1
  def submissions_location
    PrivateFiles.root.join('contest_files', 'submissions', "kontes#{contest_id}", "no#{problem_no}")
  end

  def compress_submissions
    paths = submission_pages.includes(long_submission: :long_problem).map(&:path)
    ZipFileGenerator.new(paths).write
  end

  def autofill
    long_submissions.each do |ls|
      tm = ls.temporary_markings.pluck(:mark)
      # KTOM REVIEW 3.5.1
      ls.update!(score: tm.first) if tm.first && tm.all? { |x| x == tm.first }
    end
  end

  scope(:in_time, lambda {
    where('start_time IS NULL OR start_time <= ?', Time.zone.now)
    .where('end_time IS NULL OR end_time >= ?', Time.zone.now)
  })

  def start_time_is_nil
    start_time.nil?
  end

  # KTOM REVIEW 3.5.1
  def end_time_is_nil
    end_time.nil?
  end

end
