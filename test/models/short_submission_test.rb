# frozen_string_literal: true

# == Schema Information
#
# Table name: short_submissions
#
#  id               :integer          not null, primary key
#  short_problem_id :integer          not null
#  answer           :string           not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  user_contest_id  :integer          not null
#
# Indexes
#
#  index_short_submissions_on_short_problem_id_and_user_contest_id  (short_problem_id,user_contest_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (short_problem_id => short_problems.id) ON DELETE => cascade
#  fk_rails_...  (user_contest_id => user_contests.id) ON DELETE => cascade
#
require 'test_helper'

class ShortSubmissionTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.4 | Check problems and submissions
  test 'short submission associations' do
    assert_equal ShortSubmission.reflect_on_association(:user_contest).macro,
                 :belongs_to,
                 'Short Submission relation is not belongs to user contest.'
    assert_equal ShortSubmission.reflect_on_association(:short_problem).macro,
                 :belongs_to,
                 'Short Submission relation is not has many short problem.'
  end
end
