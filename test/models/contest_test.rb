# frozen_string_literal: true

require 'test_helper'

class ContestTest < ActiveSupport::TestCase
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
    c = contest(start: -5, ends: -3, feedback: 45)
    assert_equal Contest.next_important_contest.id, c.id,
                 'Next important contest does not return closest ' \
                 'end/feedback time'
  end

  test 'next important contest returns closest feedback or end time 2' do
    contest(ends: 30, feedback: 45)
    c = contest(start: -5, ends: -3, result: 20, feedback: 25)
    assert_equal Contest.next_important_contest.id, c.id,
                 'Next important contest does not return closest ' \
                 'end/feedback time'
  end

  test 'next important contest returns closest feedback or end time 3' do
    contest(ends: 30, feedback: 45)
    c = contest(ends: 20, feedback: 90)
    assert_equal Contest.next_important_contest.id, c.id,
                 'Next important contest does not return closest ' \
                 'end/feedback time'
  end

  test 'refresh contest' do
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
    assert_nil contest(timer: '').timer
    assert_nil contest(timer: nil).timer
  end

  private def contest(start: 0, ends: 20, result: 40, feedback: 60, timer: nil)
    Contest.create!(name: 'Kontes Coba', start_time: Time.zone.now + start.seconds,
                    end_time: Time.zone.now + ends.seconds, result_time: Time.zone.now + result.seconds,
                    feedback_time: Time.zone.now + feedback.seconds, timer: timer)
  end
end
