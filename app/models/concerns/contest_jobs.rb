# frozen_string_literal: true

module ContestJobs
  extend ActiveSupport::Concern

  def prepare_jobs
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
    ContestJob.where(queue: "#{ContestJob::PREFIX}#{id}", priority: 10, failed_at: nil)
              .where('run_at > ?', Time.current).delete_all
  end

  private def jobs_on_contest_end
    ContestJob.enqueue(self, 'finish', end_time)
  end

  private def prepare_emails
    [['contest_starting', start_time], ['contest_ending', end_time],
     ['feedback_ending', feedback_time], ['contest_started', start_time]].each do |event|
      Notification.where(event: event.first).find_each do |n|
        ContestJob.enqueue(self, 'notify', event.second - n.seconds.to_i, n.id)
      end
    end
  end

  private def jobs_on_result_released
    notification = Notification.find_by(event: 'results_released')
    ContestJob.enqueue(self, 'notify', nil, notification.id) if notification
    ContestJob.enqueue(self, 'refresh')
    if feedback_closed?
      ContestJob.enqueue(self, 'finalize')
      ContestJob.enqueue(self, 'certificates')
    end
  end

  private def jobs_on_feedback_time_end
    ContestJob.enqueue(self, 'finalize', feedback_time)
    ContestJob.enqueue(self, 'certificates', feedback_time)
    ContestJob.enqueue(self, 'refresh', feedback_time)
  end

  private def backup_files
    7.times { |i| ContestJob.enqueue(self, 'backup', end_time - (2 * i).hours) }
    day = end_time - 1.day
    while day > [start_time, Time.current].max
      ContestJob.enqueue(self, 'backup', day)
      day -= 1.day
    end
  end
end
