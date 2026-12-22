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
require 'test_helper'

class LongSubmissionTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.4 | Check problems and submissions
  test 'long submission associations' do
    assert_equal LongSubmission.reflect_on_association(:user_contest).macro,
                 :belongs_to,
                 'Long Submission relation is not belongs to user contests.'
    assert_equal LongSubmission.reflect_on_association(:long_problem).macro,
                 :belongs_to,
                 'Long Submission relation is not belongs to long problem.'
    assert_equal LongSubmission.reflect_on_association(:submission_pages).macro,
                 :has_many,
                 'Long Submission relation is not has many submission pages.'
    assert_equal LongSubmission.reflect_on_association(:temporary_markings)
                               .macro,
                 :has_many,
                 'Long Submission relation is not has many temporary markings.'
  end
# KTOM REVIEW 5.2.4
end
