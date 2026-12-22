# frozen_string_literal: true

require 'test_helper'

class PointTransactionTest < ActiveSupport::TestCase
  test 'point_transaction associations' do
    assert_equal PointTransaction.reflect_on_association(:user).macro,
                 :belongs_to,
                 'PointTransaction relation is not belongs to user.'
  end
end
