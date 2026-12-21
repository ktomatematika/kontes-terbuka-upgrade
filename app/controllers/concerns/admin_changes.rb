# frozen_string_literal: true

module AdminChanges
  # Serialize privileged changes, then recheck the cookie and grants under lock.
  def as_admin
    User.transaction do
      User.connection_pool.with_connection do |db|
        db.execute('SELECT pg_advisory_xact_lock(20261221, 52)')
      end
      actor = User.lock.find(current_user.id)
      raise CanCan::AccessDenied unless actor.auth_token == cookies[:auth_token]

      Ability.new(actor).authorize!(:manage, Role)
      yield
    end
  end

  def audit_change(operation, target, outcome)
    Ajat.info "admin_change|actor:#{current_user.id}|target:#{target&.id}|operation:#{operation}|outcome:#{outcome}"
  end

  private :as_admin, :audit_change
end
