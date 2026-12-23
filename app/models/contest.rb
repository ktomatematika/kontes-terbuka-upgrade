# frozen_string_literal: true

# == Schema Information
#
# Table name: contests
#
#  id                          :integer          not null, primary key
#  name                        :string           not null
#  start_time                  :datetime         not null
#  end_time                    :datetime         not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  problem_pdf_file_name       :string
#  problem_pdf_content_type    :string
#  problem_pdf_file_size       :integer
#  problem_pdf_updated_at      :datetime
#  rule                        :text             default("")
#  result_time                 :datetime         not null
#  feedback_time               :datetime         not null
#  gold_cutoff                 :integer          default(0), not null
#  silver_cutoff               :integer          default(0), not null
#  bronze_cutoff               :integer          default(0), not null
#  result_released             :boolean          default(FALSE), not null
#  problem_tex_file_name       :string
#  problem_tex_content_type    :string
#  problem_tex_file_size       :integer
#  problem_tex_updated_at      :datetime
#  marking_scheme_file_name    :string
#  marking_scheme_content_type :string
#  marking_scheme_file_size    :integer
#  marking_scheme_updated_at   :datetime
#  book_promo                  :string
#  timer                       :string
#
# Indexes
#
#  index_contests_on_end_time       (end_time)
#  index_contests_on_feedback_time  (feedback_time)
#  index_contests_on_result_time    (result_time)
#  index_contests_on_start_time     (start_time)
#

class Contest < ActiveRecord::Base
  include ContestAttributes
  # KTOM REVIEW 3.4.1 | Maintain the contest lifecycle
  # Attachments
  include ContestFiles
  include ContestJobs
  include ContestJobSpecifics

  # Callbacks
  before_create do
    # KTOM REVIEW 3.4.1
    self.rule = Social.default_rules
  end

  after_save :prepare_jobs
  after_destroy { ContestJob.where(queue: "#{ContestJob::PREFIX}#{id}").delete_all }
  after_destroy_commit { FileUtils.rm_f(results_location) }

  # Associations
  has_many :user_contests
  has_many :users, through: :user_contests

  has_many :short_problems
  has_many :short_submissions, through: :short_problems

  # KTOM REVIEW 3.4.1
  has_many :long_problems, dependent: :destroy
  has_many :long_submissions, through: :long_problems
  has_many :submission_pages, through: :long_submissions

  has_many :feedback_questions
  has_many :feedback_answers, through: :feedback_questions

  # KTOM REVIEW 3.4.1
  # Validations
  validates :name, :start_time, :end_time, :result_time, :feedback_time, presence: true
  validates :gold_cutoff, :silver_cutoff, :bronze_cutoff, numericality: { only_integer: true }
  validates :start_time, comparison: { less_than_or_equal_to: :end_time }, if: -> { start_time && end_time }
  validates :end_time, comparison: { less_than_or_equal_to: :result_time }, if: -> { end_time && result_time }
  validates :result_time, comparison: { less_than_or_equal_to: :feedback_time }, if: -> { result_time && feedback_time }

  validate :result_released_when_contest_ended
  def result_released_when_contest_ended
    # KTOM REVIEW 3.4.1
    return unless result_released && (!end_time || !ended?)

    errors.add :result_released, 'after contest ended'
  end

  validate :result_released_with_nonzero_feedback_questions
  def result_released_with_nonzero_feedback_questions
    return unless result_released && feedback_questions.empty?

    errors.add :result_released, 'must have > 0 feedback questions'
  end

  # KTOM REVIEW 3.4.1
  using TimeParser
  def timer=(value)
    @bad_timer = false
    if value.is_a?(String) && value.present?
      if value.match?(/\A\d{2}:[0-5]\d:[0-5]\d\z/)
        value = value.parse_hhmmss
      else
        @bad_timer = true
        value = nil
      end
    end
    super(value.presence)
  end

  validate { errors.add(:timer, :invalid) if @bad_timer }

  def timer_text
    return unless timer

    hours, rest = timer.to_i.divmod(3600)
    format('%02d:%02d:%02d', hours, *rest.divmod(60))
  end

  def self.next_contest
    Contest.where('end_time > ?', Time.zone.now).order('end_time')[0]
  end

  def self.next_important_contest
    next_feedback = Contest.where('feedback_time > ?', Time.zone.now)
                           .order('feedback_time')[0]
    next_end = Contest.where('end_time > ?', Time.zone.now)
                      .order('end_time')[0]
    return next_end if next_feedback.nil?
    return next_feedback if next_end.nil?
    return next_feedback if next_feedback.feedback_time < next_end.end_time

    next_end
  end

  def self.count_sql(table)
    return unless ActiveRecord::Base.connection.tables.include?(table)

    Contest.joins(table.to_sym).group('contests.id')
           .select("contests.id, count(#{table}) AS #{table}_count").to_sql
  end

  scope(:currently_in_contest, lambda {
    where('start_time <= ? AND ? <= end_time', Time.zone.now, Time.zone.now)
  })

  def refresh
    prepare_jobs
    # KTOM REVIEW 3.4.1
    ContestJob.enqueue(self, 'refresh')
  end

  def feedback_locked?
    result_released? || FeedbackAnswer.where(feedback_question_id: feedback_questions.select(:id)).exists?
  end

  def long_problem_max_score
    long_problems.maximum('max_score') || 0
  end
end
