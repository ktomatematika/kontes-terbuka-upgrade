# frozen_string_literal: true

# KTOM REVIEW 3.8.4 | Capture outgoing messages
# Local development and tests only. No network delivery.
module Mailgun
  extend self

  class Failed < StandardError; end
  OUTBOX = Rails.root.join('tmp/account-outbox')

  # KTOM REVIEW 3.8.4
  def deliver(user, event, token)
    raise Failed unless Rails.env.development? || Rails.env.test?

    template = Social.user_password_verification[event]
    routes = Rails.application.routes.url_helpers
    options = { host: '127.0.0.1', port: Integer(ENV.fetch('PORT', '3000')), verification: token }
    link = if event == :send_verify_email
             routes.verify_users_url(**options)
           else
             routes.reset_password_users_url(**options)
           end
    text = template['text'].sub('#{link}', link).sub('#{VERIFY_TIME_INDO}', User::VERIFY_TIME_INDO)
    message = { to: user.email, subject: template['subject'], text: text, link: link }
    if Rails.env.test?
      deliveries << message
    else
      FileUtils.mkdir_p(OUTBOX, mode: 0o700)
      path = OUTBOX.join("#{Time.now.utc.strftime('%Y%m%d%H%M%S%6N')}-#{SecureRandom.hex(4)}.txt")
      File.open(path, 'wx', 0o600) { |f| f.puts user.email, message[:subject], '', text }
    end
  # KTOM REVIEW 3.8.4
  rescue SystemCallError, IOError
    raise Failed, 'Local account outbox unavailable'
  end

  def deliveries
    @deliveries ||= []
  end

  # KTOM REVIEW 3.8.4
  def send_message(contest, user, key, template, fields = {}, subscription: nil, pdf: nil)
    raise 'Local capture only' unless Rails.env.development? || Rails.env.test?

    dir = PrivateFiles.root.join('outbox', contest.id.to_s)
    FileUtils.mkdir_p(dir, mode: 0o700)
    path = dir.join("#{key}-#{user.id}.json")
    return if path.exist?

    values = fields.merge('@contest' => contest, 'self' => contest)
    expand = ->(text) { text.gsub(/#\{([^}]+)\}/) { values.fetch(Regexp.last_match(1)).to_s } }
    wrapper = subscription ? Social.email_template_with_unsubscribe_urls : Social.email_template
    message = { to: user.email, subject: expand.call(template['subject']) }
    values['text'] = expand.call(template['text'])
    message[:text] = expand.call(wrapper)
    message[:pdf] = Base64.strict_encode64(pdf) if pdf
    Tempfile.create('capture', dir) do |file|
      file.write(JSON.generate(message))
      file.close
      File.link(file.path, path)
    end
  # KTOM REVIEW 3.8.4
  rescue Errno::EEXIST
    # A previous run already completed this delivery.
  end
end
