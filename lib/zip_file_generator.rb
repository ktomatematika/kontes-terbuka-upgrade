# frozen_string_literal: true

# KTOM REVIEW 3.7.3 | Build archives
require 'open3'

class ZipFileGenerator
  def initialize(paths)
    @paths = paths
  end

  # KTOM REVIEW 3.7.3
  def write
    raise Errno::ENOENT if @paths.empty? || @paths.any? { |path| !path.file? }

    zip, _, status = Open3.capture3('python3', '-I', '-c', <<~PY, *@paths.map(&:to_s), binmode: true)
      import sys, zipfile, os
      with zipfile.ZipFile(sys.stdout.buffer, 'w') as archive:
          for path in sys.argv[1:]:
              archive.write(path, os.path.basename(path))
    PY
    raise IOError unless status.success?

    # KTOM REVIEW 3.7.3
    zip
  end
end
