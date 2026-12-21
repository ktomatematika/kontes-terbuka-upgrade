# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user, impersonating: false)
    return unless user&.enabled? && user.verification.nil?

    user_abilities(user)
    cannot %i[change_password process_change_password], User if impersonating
    marker_abilities(user)
    return unless user.global_role?(:panitia)

    panitia_abilities(user)
    return if impersonating

    can :admin, Contest

    marking_manager_abilities(user) if user.global_role?(:marking_manager)
    admin_abilities(user) if user.global_role?(:admin)
  end

  private def user_abilities(user)
    user_related_user_abilities(user)
    can %i[index show], Contest
    can %i[new create], UserContest, user_id: user.id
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

  private def admin_abilities(_user)
    can :masq, Application
    can %i[new create update edit destroy preview], Contest
    can :manage, Role
    can %i[edit update edit_credentials], User
  end

  private def marking_manager_abilities(_user)
    can :preview, Contest
    can %i[assign_markers create_marker remove_marker], Role
  end

  private def marker_abilities(user)
    ids = user.roles.filter_map do |role|
      role.resource_id if role.name == 'marker' && role.resource_type == 'LongProblem'
    end
    return if ids.empty? || !defined?(LongProblem)

    problems = LongProblem.where(id: ids).pluck(:id, :contest_id)
    return if problems.empty?

    can :admin, Application
    can :download_marking_scheme, Contest, id: problems.map(&:second) if defined?(Contest)
    can %i[download_submissions autofill upload_report mark], LongProblem, id: problems.map(&:first)
    can %i[mark submit_mark], LongSubmission, long_problem_id: problems.map(&:first) if defined?(LongSubmission)
  end
end
