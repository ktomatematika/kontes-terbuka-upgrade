# Local capture only. One atomic file per logical delivery, even across worker restarts.
class ContestDelivery
  MESSAGES = JSON.parse(Rails.root.join('config/contest_messages.json').read)

  def initialize(contest)
    @contest = contest
    @base = "http://127.0.0.1:#{Integer(ENV.fetch('PORT', '3000'))}"
  end

  def notify(notification)
    event = notification.event
    return if %w[results_released feedback_ending].include?(event) && !@contest.result_released?

    remaining = @contest.not_full_feedback_user_contests.ids.to_set if event == 'feedback_ending'
    notification.user_notifications.includes(:user).find_each do |subscription|
      user = subscription.user
      entry = @contest.user_contests.find_by(user: user)
      next unless entry || %w[contest_starting contest_started].include?(event)
      next if event == 'feedback_ending' && !remaining.include?(entry.id)
      next unless user.enabled? && user.verification.nil?

      template = MESSAGES.fetch('email_notifications').fetch(event)
      prefix = "#{@base}/users/#{user.id}/user-notifications"
      values = {
        'time_text' => notification.time_text,
        'contest_url @contest' => "#{@base}/contests/#{@contest.to_param}",
        'UserContest::CUTOFF_CERTIFICATE' => UserContest::CUTOFF_CERTIFICATE,
        'unsubscribe_from_one_notification_url' => "#{prefix}/unsubscribe_from_one_notification/#{subscription.token}",
        'unsubscribe_from_all_notifications_url' => "#{prefix}/unsubscribe_from_all_notifications/#{subscription.token}"
      }
      capture(user, "notification-#{notification.id}", template, values, subscription: subscription)
    end
  end

  def certificates
    return unless @contest.feedback_questions.exists?

    @contest.full_feedback_user_contests.eligible_score.includes(:user).each do |entry|
      next if entry.certificate_sent?
      next unless entry.user.enabled? && entry.user.verification.nil?

      html = ApplicationController.render(template: 'contests/certificate', layout: false,
                                          locals: { entry: entry, contest: @contest })
      pdf = @contest.render_pdf(html)
      capture(entry.user, 'certificate', MESSAGES.dig('certificate_manager', 'send_certificate'), {}, pdf: pdf)
      entry.update!(certificate_sent: true)
    end
  end

  def capture(user, key, template, fields = {}, subscription: nil, pdf: nil)
    raise 'Local capture only' unless Rails.env.development? || Rails.env.test?

    dir = PrivateFiles.root.join('outbox', @contest.id.to_s)
    FileUtils.mkdir_p(dir, mode: 0o700)
    path = dir.join("#{key}-#{user.id}.json")
    return if path.exist?

    values = fields.merge('@contest' => @contest, 'self' => @contest)
    expand = ->(text) { text.gsub(/#\{([^}]+)\}/) { values.fetch(Regexp.last_match(1)).to_s } }
    wrapper = MESSAGES.fetch(subscription ? 'email_template_with_unsubscribe_urls' : 'email_template')
    message = { to: user.email, subject: expand.call(template.fetch('subject')) }
    values['text'] = expand.call(template.fetch('text'))
    message[:text] = expand.call(wrapper)
    message[:pdf] = Base64.strict_encode64(pdf) if pdf
    Tempfile.create('capture', dir) do |file|
      file.write(JSON.generate(message))
      file.close
      File.link(file.path, path)
    end
  rescue Errno::EEXIST
    # A previous run already completed this delivery.
  end
end
