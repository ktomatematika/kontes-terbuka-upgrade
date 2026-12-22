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

require 'test_helper'

class ContestTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.3 | Check contest records
  test 'contest associations' do
    assert_equal Contest.reflect_on_association(:user_contests).macro,
                 :has_many,
                 'Contest does not have many user contests.'
    assert_equal Contest.reflect_on_association(:short_problems).macro,
                 :has_many,
                 'Contest does not have many short problems.'
    assert_equal Contest.reflect_on_association(:long_problems).macro,
                 :has_many,
                 'Contest does not have many long problems.'
    assert_equal Contest.reflect_on_association(:feedback_questions).macro,
                 :has_many,
                 'Contest does not have many feedback questions.'
  end

  # KTOM REVIEW 5.2.3
  setup { travel_to Time.utc(2026, 12, 1) }

  test 'next contest returns next smallest contest end time' do
    contest(start: -5, ends: -3)
    c = contest(ends: 5)
    contest(ends: 10)
    contest(ends: 20)
    assert_equal Contest.next_contest.id, c.id,
                 'Next contest does not return the contest with smallest ' \
  'end time from now'
  end

  test 'next important contest returns closest feedback or end time' do
    # KTOM REVIEW 5.2.3
    c = contest(start: -5, ends: -3, feedback: 45)
    assert_equal Contest.next_important_contest.id, c.id,
                 'Next important contest does not return closest ' \
                 'end/feedback time'
  end

  test 'next important contest returns closest feedback or end time 2' do
    # KTOM REVIEW 5.2.3
    contest(ends: 30, feedback: 45)
    c = contest(start: -5, ends: -3, result: 20, feedback: 25)
    assert_equal Contest.next_important_contest.id, c.id,
                 'Next important contest does not return closest ' \
                 'end/feedback time'
  end

  test 'next important contest returns closest feedback or end time 3' do
    # KTOM REVIEW 5.2.3
    contest(ends: 30, feedback: 45)
    c = contest(ends: 20, feedback: 90)
    assert_equal Contest.next_important_contest.id, c.id,
                 'Next important contest does not return closest ' \
                 'end/feedback time'
  end

  test 'refresh contest' do
    # KTOM REVIEW 5.2.3
    c = contest
    c.refresh

    jobs = ContestJob.where(queue: "#{ContestJob::PREFIX}#{c.id}", priority: 0).select do |j|
      JSON.parse(j.handler)['action'] == 'refresh'
    end
    assert_equal jobs.count, 1, 'Refresh results pdf not created.'
    assert_in_delta Time.zone.now, jobs.first.run_at, 5,
                    'Calling refresh does not refresh immediately.'
  end

  test 'nil timer if blank' do
    # KTOM REVIEW 5.2.3
    assert_nil contest(timer: '').timer
    assert_nil contest(timer: nil).timer
  end

  private def contest(start: 0, ends: 20, result: 40, feedback: 60, timer: nil)
    Contest.create!(name: 'Kontes Coba', start_time: Time.zone.now + start.seconds,
                    end_time: Time.zone.now + ends.seconds, result_time: Time.zone.now + result.seconds,
                    feedback_time: Time.zone.now + feedback.seconds, timer: timer)
  end
end
