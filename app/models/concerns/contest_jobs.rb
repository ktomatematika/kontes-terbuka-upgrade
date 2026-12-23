# frozen_string_literal: true

module ContestJobs
  extend ActiveSupport::Concern

  def prepare_jobs
    # KTOM REVIEW 3.8.1 | Schedule contest work
    return unless Rails.env.development? || Rails.env.test?

    if saved_changes.keys.intersect?(%w[start_time end_time feedback_time])
      destroy_prepared_jobs
      jobs_on_contest_end
      prepare_emails
      jobs_on_feedback_time_end
      backup_files
    end
    jobs_on_result_released if saved_change_to_result_released? && result_released?
  end

  private def destroy_prepared_jobs
    # KTOM REVIEW 3.8.1
    ContestJob.where(queue: "#{ContestJob::PREFIX}#{id}", priority: 10, failed_at: nil)
              .where('run_at > ?', Time.current).delete_all
  end

  private def jobs_on_contest_end
    ContestJob.enqueue(self, 'finish', end_time)
  end

  private def prepare_emails
    [['contest_starting', start_time], ['contest_ending', end_time],
     ['feedback_ending', feedback_time]].each do |event|
      Notification.where(event: event.first).find_each do |n|
        ContestJob.enqueue(self, 'notify', event.second - n.seconds.to_i, n.id)
      end
    end

    Notification.where(event: 'contest_started').find_each do |n|
      ContestJob.enqueue(self, 'notify', start_time, n.id)
    end
  end

  # KTOM REVIEW 3.8.1
  private def jobs_on_result_released
    notification = Notification.find_by(event: 'results_released')
    ContestJob.enqueue(self, 'notify', nil, notification.id) if notification
    ContestJob.enqueue(self, 'refresh')
    if feedback_closed?
      ContestJob.enqueue(self, 'finalize')
      ContestJob.enqueue(self, 'certificates')
    end
  end

  # KTOM REVIEW 3.8.1
  private def jobs_on_feedback_time_end
    ContestJob.enqueue(self, 'finalize', feedback_time)
    ContestJob.enqueue(self, 'certificates', feedback_time)
    ContestJob.enqueue(self, 'refresh', feedback_time)
  end

  private def backup_files
    # KTOM REVIEW 3.8.1
    # Backup on end_time - 0, 2, 4, 6, 8, 10, 12 hours
    7.times do |i|
      ContestJob.enqueue(self, 'backup', end_time - (2 * i).hours)
    end

    # Backup on end_time - 1, 2, ... days until contest starts
    day = 1
    loop do
      # KTOM REVIEW 3.8.1
      break if end_time - day.days <= [start_time, Time.current].max

      ContestJob.enqueue(self, 'backup', end_time - day.days)
      day += 1
    end
  end
end
