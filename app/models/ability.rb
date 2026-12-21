# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user&.enabled? && user.verification.nil?

    user_abilities(user)
    panitia_abilities(user) if global_panitia?(user)
  end

  private def global_panitia?(user)
    user.roles.any? do |role|
      role.name == 'panitia' && role.resource_type.nil? && role.resource_id.nil?
    end
  end

  private def user_abilities(user)
    user_related_user_abilities(user)
  end

  private def user_related_user_abilities(user)
    can :show, User, enabled: true
    can :index, User
    can %i[show_full edit update change_password process_change_password
           referrer_update], User, id: user.id
  end

  private def panitia_abilities(_user)
    can %i[index_full show_full show], User
  end
end
