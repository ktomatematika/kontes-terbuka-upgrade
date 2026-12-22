# frozen_string_literal: true

# == Schema Information
#
# Table name: referrers
#
#  id         :integer          not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_referrers_on_name  (name) UNIQUE
#
class Referrer < ActiveRecord::Base

  # KTOM REVIEW 3.3.1 | Protect administrative changes
  # Associations
  has_many :users

  # Display methods
  def to_s
    name
  end
end
