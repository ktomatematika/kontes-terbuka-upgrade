class HomeController < ApplicationController
  include AdminChanges
  skip_before_action :require_login, only: %i[privacy terms contact portrait faq book donate about]

  rescue_from CanCan::AccessDenied do
    audit_masq(action_name, session[:masq_target_id], 'denied')
    head :forbidden
  end

  def index
    @next_important_contest = Contest.next_important_contest
    @prev_contests = Contest.where('end_time < ?', Time.zone.now)
                            .limit(8).order('end_time desc')

    if @next_important_contest
      entry = current_user.user_contests.find_by(contest: @next_important_contest)
      @deadline = [entry&.end_time, @next_important_contest.end_time].compact.min
    end
  end

  def faq; end
  def donate; end
  def book; end

  def portrait
    profile = AboutUser.joins(:user).where(users: { enabled: true, verification: nil }).find(params[:id])
    path = profile.thumbnail
    return head :not_found unless path&.file?

    send_file path.to_s, type: 'image/png', disposition: 'inline'
  end

  def about
    @alumni, @team = AboutUser.joins(:user).where(users: { enabled: true, verification: nil })
                              .order(:name).partition(&:is_alumni)
  end

  def privacy; end
  def terms; end
  def contact; end

  def admin
    authorize! :masq, Application
  end

  def reset_referrers
    as_admin do
      User.where(referrer: Referrer.find_by!(name: 'Lainnya')).update_all(referrer_id: nil)
      audit_change('reset_referrers', nil, 'success')
    end
    redirect_to admin_path, notice: 'Lainnya dibuang semua!'
  end

  def masq
    authorize! :masq, Application
    name = params[:username]
    target = as_admin do
      active_accounts.find_by(username: name.downcase) if name.is_a?(String) && name.present?
    end
    if !target || target.id == actor.id
      audit_masq('start', target&.id, 'rejected')
      return redirect_to admin_path, alert: 'Ga ketemu usernya :('
    end

    reset_session
    session[:masq_login] = Digest::SHA256.hexdigest(actor.auth_token)
    session[:masq_target_id] = target.id
    audit_masq('start', target.id, 'success')
    redirect_to root_path
  end

  def unmasq
    raise CanCan::AccessDenied unless masq_username

    audit_masq('exit', current_user.id, 'success')
    reset_session
    redirect_to root_path, notice: 'Unmasq!'
  end
end
