# frozen_string_literal: true

require 'test_helper'

class SubmissionPageTest < ActiveSupport::TestCase
  test 'submission_page associations' do
    assert_equal SubmissionPage.reflect_on_association(:long_submission).macro,
                 :belongs_to,
                 'SubmissionPage relation is not belongs to long submissions.'
  end
end
