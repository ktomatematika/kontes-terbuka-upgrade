# frozen_string_literal: true

# == Schema Information
#
# Table name: temporary_markings
#
#  id                 :integer          not null, primary key
#  user_id            :integer          not null
#  long_submission_id :integer          not null
#  mark               :integer
#  tags               :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
# Indexes
#
#  index_temporary_markings_on_user_id_and_long_submission_id  (user_id,long_submission_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (long_submission_id => long_submissions.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
require 'test_helper'

class TemporaryMarkingTest < ActiveSupport::TestCase
  # KTOM REVIEW 5.2.4 | Check problems and submissions
  test 'temporary_marking associations' do
    assert_equal TemporaryMarking.reflect_on_association(:user).macro,
                 :belongs_to,
                 'TemporaryMarking relation is not belongs to users.'
    assert_equal TemporaryMarking.reflect_on_association(:long_submission)
                                 .macro, :belongs_to,
                 'TemporaryMarking relation is not belongs to long_submission.'
  end
end
