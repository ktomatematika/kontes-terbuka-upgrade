# frozen_string_literal: true

class UsersController < ApplicationController
  include UserPasswordController
  # KTOM REVIEW 3.2.1 | Register and edit accounts
  include AdminChanges

  guest_actions = %i[new check_unique create
                     process_forgot_password reset_password
                     process_reset_password verify]
  skip_before_action :require_login, only: guest_actions
  # KTOM REVIEW 3.2.1
  before_action :load_and_authorize_user, except: guest_actions + %i[index maintenance]
  rate_limit to: 60, within: 1.minute, only: :check_unique, name: 'availability'
  rate_limit to: 15, within: 1.minute, only: %i[create process_forgot_password], name: 'delivery'

  def new
    if current_user.nil?
      redirect_to sign_users_path(anchor: 'register')
    else
      redirect_to root_path
    end
  end

  def create
    user = User.new(user_params)

    # KTOM REVIEW 3.2.1
    if local_registration? && user.save
      user.send_verify_email
      redirect_to sign_users_path(anchor: 'login'), notice: 'Registrasi berhasil! ' \
        'Sekarang, lakukan verifikasi dengan membuka link yang telah ' \
        'kami berikan di email Anda.'
    else
      # KTOM REVIEW 3.2.1
      registration_failed(user)
    end
  rescue ActiveRecord::RecordNotUnique
    registration_failed(user)
  end

  def destroy
    as_admin do
      target = User.lock.find(@user.id)
      return head :forbidden if target == current_user || target.global_role?(:admin)
      return head :conflict if target.user_contests.exists? || target.point_transactions.exists?

      target.roles.clear
      target.about_user&.destroy!
      target.destroy!
      audit_change('destroy', target, 'success')
    end
    redirect_to users_path, notice: 'User berhasil didelete!'
  end

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def show
    # KTOM REVIEW 3.2.1
    return head :not_acceptable unless request.format.html?

    user_contests_processed = UserContest.from(UserContest.processed, :user_contests)
    @user_contests = user_contests_processed.joins(:contest).order(contest_id: :desc)
                                            .where(contests: { result_released: true },
                                                   user: @user)
                                            .paginate(page: profile_page(:page_history), per_page: 20)
    return unless can? :show_full, @user

    # KTOM REVIEW 3.2.1
    @point_transactions = PointTransaction.where(user: @user)
                                          .paginate(
                                            page: profile_page(:page_transactions),
                                            per_page: 5
                                          ).order(created_at: :desc)
  end

  def index
    # KTOM REVIEW 3.2.1
    authorize! :index, User
    authorize! :index_full, User if params[:hide_disabled]
    return head :not_acceptable unless request.format.html?

    params[:search] = '' unless params[:search].is_a?(String) && params[:search].valid_encoding?
    page = params[:page].to_s
    params[:page] = page.match?(/\A-?\d{1,9}\z/) ? [page.to_i.abs, 1].max : 1
    begin
      search_downcased = params[:search].downcase
    rescue ArgumentError
      search_downcased = ''
    end

    params[:search] ||= ''
    @users = User.where("username LIKE '%' || ? || '%' OR " \
                        "fullname ILIKE '%' || ? || '%'",
                        search_downcased, params[:search])
                 .paginate(page: params[:page].to_i.abs, per_page: 50)
                 .order(:username)
                 .includes(:province, :status, :roles)
    @users = @users.where(enabled: true)
  # KTOM REVIEW 3.2.1
  rescue CanCan::AccessDenied
    head :forbidden
  end

  private def profile_page(key)
    value = params[key].to_s
    value.match?(/\A[1-9]\d{0,8}\z/) ? value.to_i : 1
  end

  def edit; end

  def update
    # KTOM REVIEW 3.2.1
    admin = can?(:edit_credentials, @user)
    prms = if admin
             user_edit_params
           else
             user_edit_noncredentials_params
           end
    # KTOM REVIEW 3.2.1
    saved = if admin
              as_admin do
                @user.lock!
                @user.update_by_admin(prms)
              end
            else
              @user.update(prms)
            end
    audit_change('account_update', @user, saved ? 'success' : 'rejected') if admin
    if saved
      if @user.id == current_user.id && @user.saved_change_to_auth_token?
        cookies.delete(:auth_token)
        reset_session
        return redirect_to login_users_path, notice: 'Silakan login kembali.'
      end
      redirect_to user_path(@user), notice: 'User berhasil diupdate!'
    else
      flash.now[:alert] = 'Terdapat kesalahan!'
      # KTOM REVIEW 3.2.1
      render :edit, status: 422
    end
  rescue CanCan::AccessDenied
    audit_change('account_update', @user, 'denied')
    head :forbidden
  rescue ActiveRecord::RecordNotUnique
    audit_change('account_update', @user, 'conflict')
    flash.now[:alert] = 'Username atau email sudah digunakan.'
    render :edit, status: 422
  end

  def referrer_update
    referrer = Referrer.find_by(id: params.require(:user).permit(:referrer_id)[:referrer_id])
    return head :bad_request unless referrer

    @user.update!(referrer: referrer)
    redirect_to user_path(@user), notice: 'Terima kasih sudah mengisi!'
  end

  def check_unique
    if params[:username].is_a?(String) && params[:username].present?
      render json: !User.exists?(username: params[:username].downcase)
    elsif params[:email].is_a?(String) && params[:email].present?
      render json: !User.exists?(email: params[:email])
    else
      render json: false, status: :bad_request
    end
  end

  # KTOM REVIEW 3.2.1
  private

  def load_and_authorize_user
    id = params[:id].to_s.split('-', 2).first
    @user = id == current_user.id.to_s ? current_user : User.find_by(id: id)
    return head :not_found unless @user && [@user.id.to_s, @user.to_param].include?(params[:id])

    authorize! action_name.to_sym, @user
  rescue CanCan::AccessDenied
    head :not_found
  end

  # KTOM REVIEW 3.2.1
  # Local stand-in only. Production registration stays unrouted pending reCAPTCHA.
  def local_registration?
    (Rails.env.development? || Rails.env.test?) && params[:recaptcha] == 'local'
  end

  def registration_failed(user)
    @user = user
    flash.now[:alert] = 'Terdapat kesalahan dalam registrasi. Periksa kembali data Anda.'
    render 'welcome/sign', status: 422
  end

  private def user_params
    params.require(:user).permit(:username, :email, :password,
                                 :password_confirmation, :fullname,
                                 :province_id, :status_id, :color_id,
                                 :school, :referrer_id, :terms_of_service,
                                 :osn)
  end

  private def user_edit_params
    params.require(:user).permit(:username, :email, :timezone,
                                 :fullname, :province_id, :status_id, :color_id,
                                 :school)
  end

  private def user_edit_noncredentials_params
    params.require(:user).permit(:timezone, :fullname, :province_id,
                                 :status_id, :color_id, :school)
  end
end
