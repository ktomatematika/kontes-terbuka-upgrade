# frozen_string_literal: true

# Local development and tests only. No network delivery.
class AccountDelivery
  class Failed < StandardError; end
  OUTBOX = Rails.root.join('tmp/account-outbox')
  MESSAGES = JSON.parse(File.read(Rails.root.join('config/account_messages.json')))

  def self.deliver(user, event, token)
    raise Failed unless Rails.env.development? || Rails.env.test?

    template = MESSAGES.fetch(event.to_s)
    routes = Rails.application.routes.url_helpers
    options = { host: '127.0.0.1', port: Integer(ENV.fetch('PORT', '3000')), verification: token }
    link = if event == :send_verify_email
             routes.verify_users_url(**options)
           else
             routes.reset_password_users_url(**options)
           end
    text = template.fetch('text').sub('#{link}', link).sub('#{VERIFY_TIME_INDO}', User::VERIFY_TIME_INDO)
    message = { to: user.email, subject: template.fetch('subject'), text: text, link: link }
    if Rails.env.test?
      deliveries << message
    else
      FileUtils.mkdir_p(OUTBOX, mode: 0o700)
      path = OUTBOX.join("#{Time.now.utc.strftime('%Y%m%d%H%M%S%6N')}-#{SecureRandom.hex(4)}.txt")
      File.open(path, 'wx', 0o600) { |f| f.puts user.email, message[:subject], '', text }
    end
  rescue SystemCallError, IOError
    raise Failed, 'Local account outbox unavailable'
  end

  def self.deliveries
    @deliveries ||= []
  end
end
