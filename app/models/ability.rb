# frozen_string_literal: true

class Ability
  include CanCan::Ability

  # KTOM REVIEW 3.3.3 | Evaluate permissions
  def initialize(user, impersonating: false)
    return unless user&.enabled? && user.verification.nil?

    user_abilities(user)
    if impersonating
      cannot %i[change_password process_change_password], User
      cannot %i[index create delete], UserNotification
    end
    marker_abilities(user)
    return unless user.global_role?(:panitia)

    # KTOM REVIEW 3.3.3
    panitia_abilities(user)
    return if impersonating

    can %i[summary admin download_problem_pdf download_reports], Contest
    can %i[create edit update destroy image], AboutUser, user_id: user.id
    problem_admin_abilities(user) if user.global_role?(:problem_admin) || user.global_role?(:admin)
    marking_manager_abilities(user) if user.global_role?(:marking_manager)
    admin_abilities(user) if user.global_role?(:admin)
  end

  private def user_abilities(user)
    contest_related_user_abilities(user)
    user_related_user_abilities(user)
  end

  private def contest_related_user_abilities(user)
    can %i[show index], Contest
    can :download_results, Contest, result_released: true
    # KTOM REVIEW 3.3.3
    can :download_problem_pdf, Contest do |contest|
      user.user_contests.exists?(contest_id: contest.id)
    end
    can :update, ShortSubmission do |record|
      eligible?(user, record.user_contest, record.short_problem)
    end
    can %i[create destroy download], LongSubmission do |record|
      eligible?(user, record.user_contest, record.long_problem)
    end
    can %i[new create], UserContest, user_id: user.id
  end

  private def eligible?(user, entry, problem)
    entry && problem && entry.user_id == user.id && entry.contest_id == problem.contest_id &&
      entry.currently_in_contest? && problem.class.in_time.exists?(problem.id)
  end

  private def user_related_user_abilities(user)
    can :show, User, enabled: true
    can :index, User
    can %i[show_full edit update change_password process_change_password
           referrer_update], User, id: user.id
    can %i[index create delete], UserNotification, user_id: user.id
  end

  # KTOM REVIEW 3.3.3
  private def panitia_abilities(_user)
    can %i[index_full show_full show], User
  end

  private def problem_admin_abilities(_user)
    can %i[read_problems clear_short clear_long update_marking_scheme], Contest
    can %i[create edit update destroy], [ShortProblem, LongProblem]
  end

  private def admin_abilities(_user)
    can %i[mark autofill upload_report download_submissions], LongProblem
    can :download_marking_scheme, Contest
    can :manual_upload, LongSubmission
    can :masq, Application
    can %i[new create update edit destroy preview refresh send_certificates], Contest
    can :manage, Role
    can %i[edit update edit_credentials destroy], User
  end

  private def marking_manager_abilities(_user)
    can %i[preview download_marking_scheme], Contest
    can %i[download_submissions mark], LongProblem
    can %i[assign_markers create_marker remove_marker], Role
  end

  # KTOM REVIEW 3.3.3
  private def marker_abilities(user)
    ids = user.roles.filter_map do |role|
      role.resource_id if role.name == 'marker' && role.resource_type == 'LongProblem'
    end
    return if ids.empty?

    # KTOM REVIEW 3.3.3
    long_problems = LongProblem.where(id: ids).pluck(:id, :contest_id)
    return if long_problems.empty?

    can :admin, Application
    can :download_marking_scheme, Contest, id: long_problems.map(&:second)
    can %i[download_submissions autofill upload_report mark],
        LongProblem, id: long_problems.map(&:first)
    can %i[mark submit_mark], LongSubmission,
        long_problem_id: long_problems.map(&:first)
  end
end
