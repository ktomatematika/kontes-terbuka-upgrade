# frozen_string_literal: true

class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
  before_action :protect_account_response, :require_login
  skip_before_action :require_login, only: :maintenance
  around_action :set_timezone
  before_action :set_color
  helper_method :current_user

  rescue_from AccountDelivery::Failed do
    Ajat.error 'account_delivery_failed'
    redirect_to sign_users_path, alert: 'Pesan gagal dikirim. Hubungi panitia untuk mencoba lagi.'
  end

  def maintenance; end

  private

  def protect_account_response
    response.headers['Referrer-Policy'] = 'strict-origin'
    no_store
  end

  def current_user
    return @current_user if defined?(@current_user)

    token = cookies[:auth_token]
    @current_user = User.includes(:roles, :color).find_by(auth_token: token, enabled: true, verification: nil) if token.present?
  end

  def require_login
    return if current_user

    redirect_to login_users_path(redirect: request.get? ? request.path : nil),
                notice: 'Anda perlu masuk terlebih dahulu.'
  end

  def set_color
    color_data = current_user&.color&.name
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

  def set_timezone
    zone = { 'WITA' => 'Asia/Makassar', 'WIT' => 'Asia/Jayapura' }.fetch(current_user&.timezone, 'Asia/Jakarta')
    Time.use_zone(TZInfo::Timezone.get(zone)) { yield }
  end
end
