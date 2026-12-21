# frozen_string_literal: true

Rails.application.config.filter_parameters += %i[password authenticity_token submission marking answer auth_token verification salt email username redirect]

# Verification secrets are path segments, outside the normal query-string filter.
module FilterAccountLinks
  def filtered_path
    super.gsub(%r{(/users/(?:verify|reset-password)/)[^/?]+}) { "#{$1}[FILTERED]" }
  end
end

ActionDispatch::Request.prepend(FilterAccountLinks)
