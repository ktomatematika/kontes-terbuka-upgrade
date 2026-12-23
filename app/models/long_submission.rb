# frozen_string_literal: true

# == Schema Information
#
# Table name: long_submissions
#
#  id              :integer          not null, primary key
#  long_problem_id :integer          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  score           :integer
#  feedback        :string           default(""), not null
#  user_contest_id :integer          not null
#
# Indexes
#
#  index_long_submissions_on_long_problem_id_and_user_contest_id  (long_problem_id,user_contest_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (long_problem_id => long_problems.id) ON DELETE => cascade
#  fk_rails_...  (user_contest_id => user_contests.id) ON DELETE => cascade
#
class LongSubmission < ActiveRecord::Base

  # KTOM REVIEW 3.5.3 | Store long answers and pages
  # Associations
  belongs_to :user_contest
  belongs_to :long_problem
  has_many :submission_pages, dependent: :destroy
  has_many :temporary_markings

  # Other ActiveRecord
  accepts_nested_attributes_for :submission_pages, allow_destroy: true,
                                                   update_only: true

  validates :score,
            numericality: { allow_nil: true, greater_than_or_equal_to: 0 }

  validate :score_does_not_exceed_long_problem_max_score
  def score_does_not_exceed_long_problem_max_score
    return unless !score.nil? && score > long_problem.max_score

    errors.add :score,
               "must be < long_problem.max_score (#{long_problem.max_score})"
  end

  def score_text
    score&.to_s || '-'
  end

  def self.text_to_score(txt)
    # KTOM REVIEW 3.5.3
    return nil if txt == '-'
    raise ArgumentError unless txt.to_s.match?(/\A[0-9]+\z/)

    Integer(txt, 10)
  end

  def compress
    # KTOM REVIEW 3.5.3
    ZipFileGenerator.new(submission_pages.order(:page_number).map(&:path)).write
  end

  def location
    long_problem.submissions_location.join("peserta#{user_contest_id}")
  end
end
