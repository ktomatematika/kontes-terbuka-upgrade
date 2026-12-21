class ContestTasks
  def initialize(contest)
    @contest = contest
    @delivery = ContestDelivery.new(contest)
  end

  def perform(payload)
    case payload.fetch('action')
    when 'notify'
      notification = Notification.find(payload.fetch('notification'))
      @delivery.notify(notification) unless expired?(notification.event)
    when 'finish'
      finish if @contest.ended?
    when 'finalize'
      return unless @contest.feedback_closed? && @contest.result_released?

      snapshot
      @contest.award_points
      veterans
    when 'certificates'
      @delivery.certificates if @contest.feedback_closed? && @contest.result_released?
    when 'refresh'
      return unless @contest.result_released?

      html = ApplicationController.render(template: 'contests/download_results', layout: false,
                                          locals: { contest: @contest })
      @contest.refresh_results_pdf(html)
    when 'backup'
      snapshot
    else
      raise ArgumentError, 'Unknown local contest task'
    end
  end

  private

  def expired?(event)
    case event
    when 'contest_starting' then @contest.started?
    when 'contest_started', 'contest_ending' then @contest.ended?
    when 'feedback_ending' then @contest.feedback_closed?
    else false
    end
  end

  def finish
    organizers = User.joins(:roles).merge(Role.global.where(name: %w[admin panitia]))
    @contest.user_contests.where(user_id: organizers.select(:id)).destroy_all
    answers = @contest.short_problems.order(:problem_no).map do |problem|
      "No. #{problem.problem_no}: #{problem.most_answer.map(&:answer)}"
    end
    User.joins(:roles).merge(Role.global.where(name: 'problem_admin')).where(enabled: true).each do |user|
      @delivery.capture(user, 'answers', { 'subject' => 'Jawaban Terbanyak', 'text' => '#{answers}' },
                        { 'answers' => answers.join("\n") })
    end
    @contest.user_contests.includes(long_submissions: :submission_pages).each do |entry|
      entry.long_submissions.each do |submission|
        next if submission.submission_pages.all? { |page| page.path.file? }

        template = ContestDelivery::MESSAGES.dig('contest_job_specifics', 'check_submissions')
        @delivery.capture(entry.user, "missing-#{submission.id}", template,
                          { 'ls.long_problem.problem_no' => submission.long_problem.problem_no,
                            '(end_time + 1.day).to_indo' => (@contest.end_time + 1.day).to_indo })
      end
    end
  end

  def veterans
    @contest.users.each do |user|
      next if user.global_role?(:veteran)
      next if user.user_contests.processed.where(contests: { result_released: true })
                  .where('marks.total_mark >= contests.gold_cutoff').limit(3).to_a.size < 3

      user.add_role(:veteran)
      @delivery.capture(user, 'veteran', ContestDelivery::MESSAGES.dig('contest_job_specifics', 'check_veteran'))
    end
  end

  def snapshot
    dir = PrivateFiles.root.join('snapshots', @contest.id.to_s)
    FileUtils.mkdir_p(dir, mode: 0o700)
    Dir.mktmpdir('snapshot', dir) do |tmp|
      %w[submissions reports problems].each do |kind|
        id = kind == 'submissions' ? "kontes#{@contest.id}" : @contest.id.to_s
        source = PrivateFiles.root.join('contest_files', kind, id)
        FileUtils.cp_r(source, File.join(tmp, kind)) if source.directory?
      end
      unless Dir.empty?(tmp)
        destination = dir.join(File.basename(tmp) + '-complete')
        destination.mkdir(0o700)
        FileUtils.mv(Dir.glob(File.join(tmp, '*')), destination)
      end
    end
    dir.glob('snapshot*-complete').sort_by(&:mtime).reverse.drop(5).each do |old|
      FileUtils.remove_entry_secure(old.to_s)
    end
  end
end
