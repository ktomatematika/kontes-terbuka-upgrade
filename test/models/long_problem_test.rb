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
require 'test_helper'

class LongProblemTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.4 | Check problems and submissions
  test 'long problem associations' do
    assert_equal LongProblem.reflect_on_association(:contest).macro,
                 :belongs_to,
                 'Long Problem relation is not belongs to contest.'
    assert_equal LongProblem.reflect_on_association(:long_submissions).macro,
                 :has_many,
                 'Long Problem relation is not has many long submissions.'
  end
end
