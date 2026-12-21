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

  def self.schedule(contest)
    return unless Rails.env.development? || Rails.env.test?

    jobs = where(queue: "#{PREFIX}#{contest.id}")
    times = { 'contest_starting' => contest.start_time, 'contest_started' => contest.start_time,
              'contest_ending' => contest.end_time, 'feedback_ending' => contest.feedback_time }
    if contest.saved_changes.keys.intersect?(%w[start_time end_time feedback_time])
      jobs.where(priority: 10, failed_at: nil).where('run_at > ?', Time.current).delete_all
      times.each do |event, time|
        Notification.where(event: event).each do |notification|
          enqueue(contest, 'notify', time - notification.seconds.to_i, notification.id)
        end
      end
      enqueue(contest, 'finish', contest.end_time)
      enqueue(contest, 'finalize', contest.feedback_time)
      enqueue(contest, 'certificates', contest.feedback_time)
      enqueue(contest, 'refresh', contest.feedback_time)
      7.times { |i| enqueue(contest, 'backup', contest.end_time - (2 * i).hours) }
      day = contest.end_time - 1.day
      while day > [contest.start_time, Time.current].max
        enqueue(contest, 'backup', day)
        day -= 1.day
      end
    end
    return unless contest.saved_change_to_result_released? && contest.result_released?

    notification = Notification.find_by(event: 'results_released')
    enqueue(contest, 'notify', nil, notification.id) if notification
    enqueue(contest, 'refresh')
    if contest.feedback_closed?
      enqueue(contest, 'finalize')
      enqueue(contest, 'certificates')
    end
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
        ContestTasks.new(contest).perform(payload) if contest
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
end
