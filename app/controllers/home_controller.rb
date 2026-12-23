# frozen_string_literal: true

class HomeController < ApplicationController
  # KTOM REVIEW 3.9.2 | Render public and account pages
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

    # KTOM REVIEW 3.9.2
    if @next_important_contest
      entry = current_user.user_contests.find_by(contest: @next_important_contest)
      @deadline = [entry&.end_time, @next_important_contest.end_time].compact.min
    end
  end

  def admin
    # KTOM REVIEW 3.9.2
    authorize! :masq, Application
    Ajat.info "app_admin|uid:#{current_user.id}|uname:#{current_user}"

    # TODO: Henry akan membereskan query n+1 ini.
    @all_lp = LongProblem.joins(:contest).order('contests.result_time DESC, long_problems.problem_no ASC')
    @long_problems = @all_lp.includes(:contest).select do |lp|
      can? :mark, lp
    end

    # KTOM REVIEW 3.9.2
    @panitia = User.joins(:roles).merge(Role.global.where(name: 'panitia')).order(:username)

    @referrers = Referrer.find_by_sql('SELECT name, ' \
                                      'COUNT(*) AS count FROM users ' \
                                      'INNER JOIN referrers ON ' \
                                      'users.referrer_id = referrers.id ' \
                                      'GROUP BY name')
  end

  def about
    # KTOM REVIEW 3.9.2
    about_users = AboutUser.joins(:user).where(users: { enabled: true, verification: nil }).order('RANDOM()')
    @team = about_users.reject(&:is_alumni)
    @alumni = about_users.select(&:is_alumni)
  end

  def faq; end

  def book; end

  def donate; end

  def privacy; end

  def terms; end

  def contact; end

  # KTOM REVIEW 3.9.2
  def portrait
    profile = AboutUser.joins(:user).where(users: { enabled: true, verification: nil }).find(params[:id])
    path = profile.thumbnail
    return head :not_found unless path&.file?

    send_file path.to_s, type: 'image/png', disposition: 'inline'
  end

  def masq
    authorize! :masq, Application
    # KTOM REVIEW 3.9.2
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
    # KTOM REVIEW 3.9.2
    raise CanCan::AccessDenied unless masq_username

    audit_masq('exit', current_user.id, 'success')
    reset_session
    redirect_to root_path, notice: 'Unmasq!'
  end
end
