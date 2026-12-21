# frozen_string_literal: true

module Impersonation
  extend ActiveSupport::Concern

  included do
    helper_method :actor, :masq_username
  end

  private

  def actor
    return @actor if defined?(@actor)

    token = cookies[:auth_token]
    @actor = active_accounts.find_by(auth_token: token) if token.present?
  end

  def active_accounts
    User.includes(:roles, :color).where(enabled: true, verification: nil)
  end

  def current_user
    @masq_target || actor
  end

  def masq_username
    @masq_target&.username
  end

  def current_ability
    @current_ability ||= Ability.new(current_user, impersonating: @masq_target.present?)
  end

  def resolve_impersonation
    target_id = session[:masq_target_id]
    return unless target_id

    if actor && session[:masq_login] == Digest::SHA256.hexdigest(actor.auth_token) &&
       Ability.new(actor).can?(:masq, Application) && target_id != actor.id
      @masq_target = active_accounts.find_by(id: target_id)
    end

    unless @masq_target
      audit_masq('clear', target_id, 'invalid')
      reset_session
      # Do not execute a stale target request with the actor's privileges.
      return if controller_name == 'sessions' && action_name == 'destroy'

      return redirect_to root_path, status: :see_other
    end

    blocked = case controller_name
              when 'sessions' then action_name == 'create'
              when 'home' then action_name == 'masq'
              when 'users' then %w[create verify reset_password process_reset_password process_forgot_password
                                    change_password process_change_password].include?(action_name)
              when 'roles' then true
              end
    if blocked
      audit_masq("#{controller_name}.#{action_name}", target_id, 'denied')
      head :forbidden
    end
  end

  def audit_masq(operation, target_id, outcome)
    Ajat.info "masq|actor:#{actor&.id}|target:#{target_id}|operation:#{operation}|outcome:#{outcome}"
  end
end
