# frozen_string_literal: true

class SessionsController < ApplicationController
  skip_before_action :require_login, only: %i[new create]
  rate_limit to: 30, within: 1.minute, only: :create

  def new
    if current_user
      redirect_to root_path
    else
      redirect_to sign_users_path(redirect: destination, anchor: 'login')
    end
  end

  def create
    user = User.get_user(params[:username])
    alert = user ? user.with_lock { login_error(user) } : 'Username atau email Anda salah.'
    if alert
      redirect_to sign_users_path(redirect: destination, anchor: 'login'), alert: alert
    else
      reset_session
      options = { value: user.auth_token, httponly: true, same_site: :lax, secure: request.ssl? }
      jar = params[:remember_me] == '1' ? cookies.permanent : cookies
      jar[:auth_token] = options
      redirect_to destination || root_path
    end
  end

  def destroy
    audit_masq('logout', current_user.id, 'success') if masq_username
    actor.with_lock do
      actor.rotate_auth_token! if actor.auth_token == cookies[:auth_token]
    end
    cookies.delete(:auth_token)
    reset_session
    redirect_to root_path, notice: 'Anda berhasil keluar.'
  end

  private

  def destination
    path = params[:redirect]
    return unless path.is_a?(String) && path.start_with?('/') && !path.start_with?('//') && !path.include?('\\')

    url_from(path)
  end

  def login_error(user)
    locked = 'Anda sudah terlalu banyak mencoba dan perlu mereset password. Silakan cek link di email Anda.'
    return locked if user.tries >= User::MAX_TRIES
    return 'Anda perlu melakukan verifikasi terlebih dahulu. Cek email Anda untuk linknya.' unless user.enabled?
    return 'Anda perlu mereset password Anda. Cek link di email Anda.' if user.verification.present?

    unless user.authenticate(params[:password])
      return locked if user.wrong_password_process

      return "Password Anda salah. Ini percobaan ke-#{user.tries} dari #{User::MAX_TRIES} Anda. Setelah itu, Anda perlu mereset password."
    end

    user.tries = 0
    user.rotate_auth_token!
    nil
  end
end
