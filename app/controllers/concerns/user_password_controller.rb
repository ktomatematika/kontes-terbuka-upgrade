# frozen_string_literal: true

module UserPasswordController
  extend ActiveSupport::Concern

  def verify
    # KTOM REVIEW 3.2.2 | Verify users and reset passwords
    activated = User.transaction do
      u = User.lock.find_by(enabled: false, verification: params.fetch(:verification))
      next false unless u && !u.verification_expired?

      # User is verified
      u.enable
      # KTOM REVIEW 3.2.2
      true
    end
    if activated
      redirect_to login_users_path,
                  notice: 'Verifikasi berhasil! Silakan login.'
    else
      invalid_link
    end
  end

  # KTOM REVIEW 3.2.2
  def reset_password
    invalid_link unless User.from_reset_link(params[:verification])
  end

  def process_reset_password
    user = nil
    result = User.transaction do
      user = User.lock.from_reset_link(params[:verification])
      next :invalid unless user

      user.replace_password(params[:new_password], params[:confirm_new_password])
    end
    case result
    when :invalid
      invalid_link
    when true
      Ajat.info "user_reset_password|uid:#{user.id}"
      # KTOM REVIEW 3.2.2
      cookies.delete(:auth_token)
      reset_session
      redirect_to login_users_path, notice: 'Password berhasil diubah! ' \
                                   'Silakan login.'
    else
      flash.now[:alert] = 'Password baru tidak cocok atau terlalu pendek! Coba lagi.'
      render :reset_password, status: 422
    end
  end

  def change_password; end

  def process_change_password
    # KTOM REVIEW 3.2.2
    result = @user.with_lock do
      next :incorrect unless @user.auth_token == cookies[:auth_token] && @user.authenticate(params[:old_password])

      @user.replace_password(params[:new_password], params[:confirm_new_password])
    end
    if result == true
      Ajat.info "user_change_password|uid:#{@user.id}"
      # KTOM REVIEW 3.2.2
      reset_session
      cookies[:auth_token] = { value: @user.auth_token, httponly: true, same_site: :lax, secure: request.ssl? }
      redirect_to user_path(@user), notice: 'Password Anda berhasil diubah!'
    else
      Ajat.warn "user_change_password_wrong_old|uid:#{@user.id}" if result == :incorrect
      flash.now[:alert] = result == :incorrect ? 'Password lama Anda salah!' : 'Password baru Anda tidak cocok atau terlalu pendek!'
      render :change_password, status: 422
    end
  end

  def process_forgot_password
    # KTOM REVIEW 3.2.2
    if params[:email].is_a?(String) && params[:email].present?
      User.transaction do
        user = User.lock.find_by(email: params[:email], enabled: true)
        user.reset_password if user
      end
    end
    # KTOM REVIEW 3.2.2
    redirect_to sign_users_path(anchor: 'login'), notice: 'Jika akun Anda aktif, cek email Anda untuk instruksi selanjutnya.'
  end

  private def invalid_link
    redirect_to sign_users_path, alert: 'Tautan verifikasi atau reset password tidak valid atau sudah kedaluwarsa.'
  end
end
