# frozen_string_literal: true

class SessionsController < ApplicationController
  # KTOM REVIEW 3.1.3 | Check credentials under a lock
  skip_before_action :require_login, only: %i[new create]
  rate_limit to: 30, within: 1.minute, only: :create

  # KTOM REVIEW 3.1.4 | Manage cookies and redirects
  def new
    if current_user
      redirect_to root_path
    else
      redirect_to sign_users_path(redirect: destination, anchor: 'login')
    end
  end

  # KTOM REVIEW 3.1.3 | Check credentials under a lock
  # Life is hard...
  def create
    user = User.get_user params[:username]

    alert = nil
    if user.nil?
      # KTOM REVIEW 3.1.3
      # Wrong username/email
      alert = 'Username atau email Anda salah.'
    else
      user.with_lock do
        if user.tries >= User::MAX_TRIES
          alert = 'Anda sudah terlalu banyak mencoba ' \
                  'dan perlu mereset password. Silakan cek link di email Anda.'
        elsif !user.enabled
          # User is not verified
          alert = 'Anda perlu melakukan verifikasi terlebih dahulu. ' \
                  'Cek email Anda untuk linknya.'
        elsif user.verification.present?
          # User is in the process of reseting password
          alert = 'Anda perlu mereset password Anda. Cek link di ' \
                  'email Anda.'
        elsif !user.authenticate(params[:password])
          # Wrong password
          if user.wrong_password_process # true iff too many tries
            alert = 'Anda sudah terlalu banyak mencoba ' \
                    'dan perlu mereset password. Silakan cek link di email Anda.'
          else
            alert = 'Password Anda salah. Ini percobaan ' \
                    "ke-#{user.tries} dari #{User::MAX_TRIES} Anda. Setelah itu, Anda " \
                    'perlu mereset password.'
          end
        else
          user.tries = 0
          user.rotate_auth_token!
        end
      end
    # KTOM REVIEW 3.1.3
    end

    # KTOM REVIEW 3.1.4 | Manage cookies and redirects
    if alert.nil?
      reset_session
      options = { value: user.auth_token, httponly: true, same_site: :lax, secure: request.ssl? }
      if params[:remember_me] == '1'
        cookies.permanent[:auth_token] = options
      else
        cookies[:auth_token] = options
      end
      redirect_to destination || root_path
    else
      # KTOM REVIEW 3.1.4
      redirect_to sign_users_path(redirect: destination, anchor: 'login'), alert: alert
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

  # KTOM REVIEW 3.1.4
  private

  def destination
    path = params[:redirect]
    return unless path.is_a?(String) && path.start_with?('/') && !path.start_with?('//') && !path.include?('\\')

    url_from(path)
  end
end
