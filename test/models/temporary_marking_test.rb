# frozen_string_literal: true

require 'test_helper'

class TemporaryMarkingTest < ActiveSupport::TestCase
  test 'temporary_marking associations' do
    assert_equal TemporaryMarking.reflect_on_association(:user).macro,
                 :belongs_to,
                 'TemporaryMarking relation is not belongs to users.'
    assert_equal TemporaryMarking.reflect_on_association(:long_submission)
                                 .macro, :belongs_to,
                 'TemporaryMarking relation is not belongs to long_submission.'
  end
end
