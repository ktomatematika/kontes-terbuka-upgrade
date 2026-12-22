# frozen_string_literal: true

class Contest < ActiveRecord::Base
  include ContestAttributes
  include ContestFiles
  after_save { ContestJob.schedule(self) }
  after_destroy { ContestJob.where(queue: "#{ContestJob::PREFIX}#{id}").delete_all }
  after_destroy_commit { FileUtils.rm_f(results_location) }

  def self.next_contest
    Contest.where('end_time > ?', Time.zone.now).order('end_time').first
  end

  def self.next_important_contest
    next_feedback = Contest.where('feedback_time > ?', Time.zone.now)
                           .order('feedback_time').first
    next_end = Contest.where('end_time > ?', Time.zone.now)
                      .order('end_time').first
    return next_end if next_feedback.nil?
    return next_feedback if next_end.nil?
    return next_feedback if next_feedback.feedback_time < next_end.end_time

    next_end
  end

  has_many :feedback_questions
  has_many :feedback_answers, through: :feedback_questions
  validate :result_released_when_contest_ended
  def result_released_when_contest_ended
    return unless result_released && (!end_time || !ended?)

    errors.add :result_released, 'after contest ended'
  end

  validate :result_released_with_nonzero_feedback_questions
  def result_released_with_nonzero_feedback_questions
    return unless result_released && feedback_questions.empty?

    errors.add :result_released, 'must have > 0 feedback questions'
  end

  has_many :short_problems
  has_many :long_problems, dependent: :destroy
  has_many :user_contests
  has_many :users, through: :user_contests

  before_create { self.rule = Rails.root.join('config/default_rules.md').read.chomp }
  validates :name, :start_time, :end_time, :result_time, :feedback_time, presence: true
  validates :gold_cutoff, :silver_cutoff, :bronze_cutoff, numericality: { only_integer: true }
  validates :start_time, comparison: { less_than_or_equal_to: :end_time }, if: -> { start_time && end_time }
  validates :end_time, comparison: { less_than_or_equal_to: :result_time }, if: -> { end_time && result_time }
  validates :result_time, comparison: { less_than_or_equal_to: :feedback_time }, if: -> { result_time && feedback_time }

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

  scope(:currently_in_contest, lambda {
    where('start_time <= ? AND ? <= end_time', Time.zone.now, Time.zone.now)
  })


  def feedback_locked?
    result_released? || FeedbackAnswer.where(feedback_question_id: feedback_questions.select(:id)).exists?
  end

  def award_points
    with_lock do
      user_contests.processed.each do |uc|
        records = PointTransaction.where(user_id: uc.user_id)
        next if records.exists?(description: to_s) || records.where('description LIKE ?', "% [#{id}]").exists?

        records.create!(description: "#{self} [#{id}]", point: uc.contest_points)
      end
    end
  end
end
