# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user&.enabled? && user.verification.nil?

    user_abilities(user)
  end

  private def user_abilities(user)
    user_related_user_abilities(user)
  end

  private def user_related_user_abilities(user)
    can %i[show show_full edit update change_password process_change_password
           referrer_update], User, id: user.id
  end
end
