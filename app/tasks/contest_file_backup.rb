# frozen_string_literal: true

class ContestFileBackup
  def backup_submissions(contest, keep = 5)
    # KTOM REVIEW 3.8.3 | Prepare certificates and backups
    dir = PrivateFiles.root.join('snapshots', contest.id.to_s)
    FileUtils.mkdir_p(dir, mode: 0o700)
    Dir.mktmpdir('snapshot', dir) do |tmp|
      sources = {
        submissions: contest.submissions_location,
        reports: contest.reports_location,
        problems: PrivateFiles.root.join('contest_files', 'problems', contest.id.to_s)
      }
      sources.each do |kind, source|
        FileUtils.cp_r(source, File.join(tmp, kind.to_s)) if source.directory?
      end
      unless Dir.empty?(tmp)
        destination = dir.join(File.basename(tmp) + '-complete')
        destination.mkdir(0o700)
        FileUtils.mv(Dir.glob(File.join(tmp, '*')), destination)
      end
    end
    trim_submissions(contest, keep)
  end

  def trim_submissions(contest, number)
    # KTOM REVIEW 3.8.3
    dir = PrivateFiles.root.join('snapshots', contest.id.to_s)
    dir.glob('snapshot*-complete').sort_by(&:mtime).reverse.drop(number).each do |old|
      FileUtils.remove_entry_secure(old.to_s)
    end
  end
end
