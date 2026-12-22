# frozen_string_literal: true

class EmailNotifications
  # KTOM REVIEW 3.8.4 | Capture outgoing messages
  attr_reader :contest

  def initialize(ctst)
    @contest = ctst
    @data = Social.email_notifications
    @base = "http://127.0.0.1:#{Integer(ENV.fetch('PORT', '3000'))}"
  end

  def ==(other)
    other.class == EmailNotifications && @contest == other.contest
  end

  # KTOM REVIEW 3.8.4
  def contest_starting(time_text, notif = nil)
    notif ||= Notification.find_by!(event: 'contest_starting', time_text: time_text)
    send_emails(notif, @data.contest_starting)
  end

  def contest_started(notif = nil)
    notif ||= Notification.find_by!(event: 'contest_started')
    send_emails(notif, @data.contest_started)
  end

  # KTOM REVIEW 3.8.4
  def contest_ending(time_text, notif = nil)
    notif ||= Notification.find_by!(event: 'contest_ending', time_text: time_text)
    send_emails(notif, @data.contest_ending)
  end

  def results_released(notif = nil)
    notif ||= Notification.find_by!(event: 'results_released')
    send_emails(notif, @data.results_released)
  end

  # KTOM REVIEW 3.8.4
  def feedback_ending(time_text, notif = nil)
    notif ||= Notification.find_by!(event: 'feedback_ending', time_text: time_text)
    send_emails(notif, @data.feedback_ending)
  end

  private def send_emails(notification, template)
    event = notification.event
    return if %w[results_released feedback_ending].include?(event) && !@contest.result_released?

    # KTOM REVIEW 3.8.4
    remaining = @contest.not_full_feedback_user_contests.ids.to_set if event == 'feedback_ending'
    notification.user_notifications.includes(:user).find_each do |subscription|
      user = subscription.user
      entry = @contest.user_contests.find_by(user: user)
      next unless entry || %w[contest_starting contest_started].include?(event)
      next if event == 'feedback_ending' && !remaining.include?(entry.id)
      next unless user.enabled? && user.verification.nil?

      prefix = "#{@base}/users/#{user.id}/user-notifications"
      values = {
        'time_text' => notification.time_text,
        'contest_url @contest' => "#{@base}/contests/#{@contest.to_param}",
        'UserContest::CUTOFF_CERTIFICATE' => UserContest::CUTOFF_CERTIFICATE,
        'unsubscribe_from_one_notification_url' => "#{prefix}/unsubscribe_from_one_notification/#{subscription.token}",
        'unsubscribe_from_all_notifications_url' => "#{prefix}/unsubscribe_from_all_notifications/#{subscription.token}"
      }
      Mailgun.send_message(@contest, user, "notification-#{notification.id}", template, values, subscription: subscription)
    end
  # KTOM REVIEW 3.8.4
  end

end
