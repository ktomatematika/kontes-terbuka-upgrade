# frozen_string_literal: true

module ActiveSupport
  class TimeWithZone
    def to_indo
      months = %w[Januari Februari Maret April Mei Juni Juli
                  Agustus September Oktober November Desember]
      long_days = %w[Minggu Senin Selasa Rabu Kamis
                     Jumat Sabtu]

      # KTOM REVIEW 2.4.5 | Load dates and social text
      "#{long_days[wday]}, #{day} #{months[month - 1]} #{year} " \
      "jam #{hour.to_s.rjust(2, '0')}:#{min.to_s.rjust(2, '0')} #{zone}"
    end
  end
end
