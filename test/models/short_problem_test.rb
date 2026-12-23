# frozen_string_literal: true

# == Schema Information
#
# Table name: short_problems
#
#  id            :integer          not null, primary key
#  contest_id    :integer          not null
#  problem_no    :integer          not null
#  statement     :string           default(""), not null
#  answer        :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  start_time    :datetime
#  end_time      :datetime
#  correct_score :integer          default(1)
#  wrong_score   :integer          default(0)
#  empty_score   :integer          default(0)
#
# Indexes
#
#  index_short_problems_on_contest_id_and_problem_no  (contest_id,problem_no) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (contest_id => contests.id) ON DELETE => cascade
#
require 'test_helper'

class ShortProblemTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.4 | Check problems and submissions
  test 'short problem associations' do
    assert_equal ShortProblem.reflect_on_association(:contest).macro,
                 :belongs_to,
                 'Short Problem relation is not belongs to contest.'
    assert_equal ShortProblem.reflect_on_association(:short_submissions).macro,
                 :has_many,
                 'Short Problem relation is not has many short submissions.'
  end
end
