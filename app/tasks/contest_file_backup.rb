# frozen_string_literal: true

class ContestFileBackup
  def backup_submissions(contest, keep = 5)
    dir = PrivateFiles.root.join('snapshots', contest.id.to_s)
    FileUtils.mkdir_p(dir, mode: 0o700)
    Dir.mktmpdir('snapshot', dir) do |tmp|
      %w[submissions reports problems].each do |kind|
        id = kind == 'submissions' ? "kontes#{contest.id}" : contest.id.to_s
        source = PrivateFiles.root.join('contest_files', kind, id)
        FileUtils.cp_r(source, File.join(tmp, kind)) if source.directory?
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
    dir = PrivateFiles.root.join('snapshots', contest.id.to_s)
    dir.glob('snapshot*-complete').sort_by(&:mtime).reverse.drop(number).each do |old|
      FileUtils.remove_entry_secure(old.to_s)
    end
  end
end
