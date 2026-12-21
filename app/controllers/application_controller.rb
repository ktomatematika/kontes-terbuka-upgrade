# frozen_string_literal: true

class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  around_action :set_timezone
  before_action :set_color

  def maintenance; end

  private def set_color
    possible_colors = %w[Merah Hijau Biru Kuning]
    @color = possible_colors[Time.zone.now.month % possible_colors.length]
  end

  private def set_timezone
    Time.use_zone(TZInfo::Timezone.get('Asia/Jakarta')) { yield }
  end
end
