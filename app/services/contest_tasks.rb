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
      @contest.check_veteran
    when 'certificates'
      @contest.send_certificates if @contest.feedback_closed? && @contest.result_released?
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
    @contest.purge_panitia
    @contest.send_most_answers
    @contest.check_submissions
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
