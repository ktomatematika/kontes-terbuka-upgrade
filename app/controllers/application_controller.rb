# frozen_string_literal: true

# KTOM REVIEW 3.1.1 | Resolve the signed-in account
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
  before_action :protect_account_response, :resolve_impersonation, :require_login
  skip_before_action :require_login, only: :maintenance
  around_action :set_timezone
  before_action :set_color
  helper_method :actor, :current_user, :masq_username

  # KTOM REVIEW 3.1.1
  rescue_from Mailgun::Failed do
    Ajat.error 'account_delivery_failed'
    redirect_to sign_users_path, alert: 'Pesan gagal dikirim. Hubungi panitia untuk mencoba lagi.'
  end

  def maintenance; end

  # KTOM REVIEW 3.1.1
  private def actor
    return @actor if defined?(@actor)

    token = cookies[:auth_token]
    @actor = active_accounts.find_by(auth_token: token) if token.present?
  end

  private def active_accounts
    User.includes(:roles, :color).where(enabled: true, verification: nil)
  end

  private def current_user
    @masq_target || actor
  end

  # KTOM REVIEW 3.1.2 | Separate impersonation from identity
  private def masq_username
    @masq_target&.username
  end

  private def current_ability
    @current_ability ||= Ability.new(current_user, impersonating: @masq_target.present?)
  end

  private def resolve_impersonation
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

  private def audit_masq(operation, target_id, outcome)
    Ajat.info "masq|actor:#{actor&.id}|target:#{target_id}|operation:#{operation}|outcome:#{outcome}"
  end

  # KTOM REVIEW 3.1.1 | Resolve the signed-in account
  private def protect_account_response
    response.headers['Referrer-Policy'] = 'strict-origin'
    no_store
  end

  private def require_login
    return if current_user

    redirect_to login_users_path(redirect: request.get? ? request.path : nil),
                notice: 'Anda perlu masuk terlebih dahulu.'
  end

  private def set_color
    color_data = current_user.nil? ? nil : current_user.color.name

    possible_colors = %w[Merah Hijau Biru Kuning]

    @color = case color_data
             when nil, 'Sistem'
               possible_colors[Time.zone.now.month % possible_colors.length]
             when 'Acak'
               possible_colors[Time.zone.now.to_i % possible_colors.length]
             else
               color_data
             end
  end

  # KTOM REVIEW 3.1.1
  private def set_timezone
    zone = if current_user.nil?
             TZInfo::Timezone.get('Asia/Jakarta')
           else
             case current_user.timezone
             when 'WIB' then TZInfo::Timezone.get('Asia/Jakarta')
             when 'WITA' then TZInfo::Timezone.get('Asia/Makassar')
             when 'WIT' then TZInfo::Timezone.get('Asia/Jayapura')
             else TZInfo::Timezone.get('Asia/Jakarta')
             end
           end
    Time.use_zone(zone) { yield }
  end

  # KTOM REVIEW 3.1.1
  private def export_csv(name)
    data = render_to_string(formats: [:csv], layout: false)
    Ajat.info "export|type:#{name}|contest_id:#{@contest.id}|user_id:#{current_user.id}"
    send_data data, filename: "#{name} #{@contest}.csv", type: 'text/csv'
  end
end
