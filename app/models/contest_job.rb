# Only consume explicitly namespaced JSON messages. Legacy YAML stays untouched.
class ContestJob < ActiveRecord::Base
  self.table_name = 'delayed_jobs'
  PREFIX = 'ktom-local-v1:'
  MAX_ATTEMPTS = 3
  scope :local, -> { where('queue LIKE ?', "#{PREFIX}%") }

  def self.schedule_expiry(user)
    raise 'Local jobs only' unless Rails.env.development? || Rails.env.test?

    where(queue: "#{PREFIX}expiry:#{user.id}").first_or_create!(
      run_at: user.created_at + User::VERIFY_TIME, handler: JSON.generate(action: 'expire_registration')
    )
  end

  def self.enqueue(contest, action, at = nil, notification = nil)
    raise 'Local jobs only' unless Rails.env.development? || Rails.env.test?
    return if at && at <= Time.current

    create!(queue: "#{PREFIX}#{contest.id}", run_at: at || Time.current, priority: at ? 10 : 0,
            handler: JSON.generate(action: action, notification: notification))
  end

  def self.run_one
    raise 'Local worker only' unless Rails.env.development? || Rails.env.test?

    candidate = local.where(failed_at: nil).where('run_at <= ?', Time.current).order(:run_at, :id).first
    return false unless candidate

    transaction do
      key = candidate.queue.delete_prefix(PREFIX)
      if key.start_with?('expiry:')
        user = User.lock.find_by(id: key.delete_prefix('expiry:'))
      else
        contest = Contest.lock.find_by(id: key)
      end
      job = local.lock.find_by(id: candidate.id, failed_at: nil)
      if job && job.run_at <= Time.current
        payload = JSON.parse(job.handler)
        user.destroy_if_unverified if user && payload['action'] == 'expire_registration'
        job.perform(contest, payload) if contest
        job.destroy!
      end
    end
    true
  rescue StandardError => error
    raise unless candidate

    failure = local.find_by(id: candidate.id)
    return true unless failure

    failure.with_lock do
      tries = failure.attempts + 1
      failure.update!(attempts: tries, last_error: error.class.name, run_at: Time.current + tries.minutes,
                        failed_at: tries >= MAX_ATTEMPTS ? Time.current : nil)
    end
    Rails.logger.error("contest_job_failed id=#{candidate.id} error=#{error.class}")
    true
  end

  def perform(contest, payload)
    case payload.fetch('action')
    when 'notify'
      notification = Notification.find(payload.fetch('notification'))
      return if expired?(contest, notification.event)

      emails = EmailNotifications.new(contest)
      case notification.event
      when 'contest_starting' then emails.contest_starting(notification.time_text, notification)
      when 'contest_started' then emails.contest_started(notification)
      when 'contest_ending' then emails.contest_ending(notification.time_text, notification)
      when 'results_released' then emails.results_released(notification)
      when 'feedback_ending' then emails.feedback_ending(notification.time_text, notification)
      else raise ArgumentError, 'Unknown notification'
      end
    when 'finish'
      finish(contest) if contest.ended?
    when 'finalize'
      return unless contest.feedback_closed? && contest.result_released?

      ContestFileBackup.new.backup_submissions(contest)
      contest.award_points
      contest.check_veteran
    when 'certificates'
      contest.send_certificates if contest.feedback_closed? && contest.result_released?
    when 'refresh'
      return unless contest.result_released?

      html = ApplicationController.render(template: 'contests/download_results', layout: false,
                                          locals: { contest: contest })
      contest.refresh_results_pdf(html)
    when 'backup'
      ContestFileBackup.new.backup_submissions(contest)
    else
      raise ArgumentError, 'Unknown local contest task'
    end
  end

  private

  def expired?(contest, event)
    case event
    when 'contest_starting' then contest.started?
    when 'contest_started', 'contest_ending' then contest.ended?
    when 'feedback_ending' then contest.feedback_closed?
    else false
    end
  end

  def finish(contest)
    contest.purge_panitia
    contest.send_most_answers
    contest.check_submissions
  end
end
