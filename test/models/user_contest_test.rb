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
require 'test_helper'
# KTOM REVIEW 5.2.3 | Check contest records
require_relative '../support/account_examples'

class UserContestTest < ActiveSupport::TestCase
  include AccountExamples

  test 'user contest associations' do
    assert_equal UserContest.reflect_on_association(:user).macro,
                 :belongs_to,
                 'UserContest relation is not belongs to users.'
    assert_equal UserContest.reflect_on_association(:contest).macro,
                 :belongs_to,
                 'UserContest relation is not belongs to contests.'
    assert_equal UserContest.reflect_on_association(:short_submissions).macro,
                 :has_many,
                 'UserContest relation is not has many short submissions.'
    assert_equal UserContest.reflect_on_association(:long_submissions).macro,
                 :has_many,
                 'UserContest relation is not has many long submissions.'
    assert_equal UserContest.reflect_on_association(:feedback_answers).macro,
                 :has_many,
                 'UserContest relation is not has many feedback answers.'
  end

  # KTOM REVIEW 5.2.3
  test 'short problem correct score' do
    c = full_contest
    ucs = c.user_contests
    sp = c.short_problems.first
    sp.update(correct_score: 3)
    uc = ucs.first
    uc.short_submissions.first.update(answer: sp.answer)

    pucs = ucs.processed
    assert_equal pucs.find(uc.id).short_mark, 3
  end

  test 'short problem wrong score' do
    # KTOM REVIEW 5.2.3
    c = full_contest
    ucs = c.user_contests
    sp = c.short_problems.first
    sp.update(wrong_score: 3)
    uc = ucs.first
    uc.short_submissions.first.update(answer: "#{sp.answer} something")

    pucs = ucs.processed
    assert_equal pucs.find(uc.id).short_mark, 3
  end

  test 'short problem empty score' do
    # KTOM REVIEW 5.2.3
    c = full_contest
    sp = c.short_problems.first
    sp.update!(empty_score: 3)
    uc = c.user_contests.first
    uc.short_submissions.first.update!(answer: '')
    assert_equal c.user_contests.processed.find(uc.id).short_mark, 3
  end

  # KTOM REVIEW 5.2.3
  private def full_contest
    c = Contest.create!(name: 'Kontes Coba', start_time: 1.hour.ago, end_time: 1.hour.from_now,
                        result_time: 2.hours.from_now, feedback_time: 3.hours.from_now)
    sp = c.short_problems.create!(problem_no: 1, statement: 'Test', answer: '1')
    uc = c.user_contests.create!(user: member)
    uc.short_submissions.create!(short_problem: sp, answer: '2')
    c
  end
end
