# frozen_string_literal: true

module ContestAttributes
  extend ActiveSupport::Concern

  def to_s
    name
  end

  def to_param
    "#{id}-#{name.downcase.gsub(/[^0-9A-Za-z ]/, '').tr(' ', '-')}"
  end

  def max_score
    short_problems.sum(:correct_score) + long_problems.sum(:max_score)
  end

  def results
    ranked = user_contests.processed.select('RANK() OVER (ORDER BY marks.total_mark DESC) AS rank')
    UserContest.from(ranked, :user_contests).order(:rank, :id)
  end

  def started?
    Time.zone.now >= start_time
  end

  def ended?
    Time.zone.now >= end_time
  end

  def feedback_closed?
    Time.zone.now >= feedback_time
  end

  def currently_in_contest?
    started? && !ended?
  end

end
