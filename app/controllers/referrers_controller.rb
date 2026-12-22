# frozen_string_literal: true

class ReferrersController < ApplicationController
  # KTOM REVIEW 3.3.1 | Protect administrative changes
  include AdminChanges
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def reset
    # KTOM REVIEW 3.3.1
    as_admin do
      lainnya = Referrer.find_by!(name: 'Lainnya')
      # TODO: Rails is hard
      # rubocop:disable Rails/SkipsModelValidations
      User.where(referrer: lainnya).update_all(referrer_id: nil)
      # rubocop:enable Rails/SkipsModelValidations
      audit_change('reset_referrers', nil, 'success')
    end
    redirect_to admin_path, notice: 'Lainnya dibuang semua!'
  end
end
