# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# KTOM REVIEW 2.4.4 | Filter account details from logs
# Configure sensitive parameters which will be filtered from the log file.
Rails.application.config.filter_parameters += %i[password authenticity_token submission problem_pdf problem_tex image report marking_scheme marking answer token auth_token verification salt email username redirect]

# Verification secrets are path segments, outside the normal query-string filter.
module FilterAccountLinks
  def filtered_path
    super.gsub(%r{(/users/(?:verify|reset-password|[^/]+/user-notifications/unsubscribe_from_(?:one_notification|all_notifications))/)[^/?]+}) { "#{$1}[FILTERED]" }
  end
end

ActionDispatch::Request.prepend(FilterAccountLinks)
