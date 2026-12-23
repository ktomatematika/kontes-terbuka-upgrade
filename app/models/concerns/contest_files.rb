# frozen_string_literal: true

# KTOM REVIEW 3.7.1 | Store contest files privately
require 'open3'

module ContestFiles
  extend ActiveSupport::Concern
  include PrivateFiles

  def compress_reports
    # KTOM REVIEW 3.7.1
    paths = long_problems.filter_map { |problem| problem.file_path(:report) }
    ZipFileGenerator.new(paths).write
  end

  # For results pdf
  def results_location
    # KTOM REVIEW 3.7.1
    PrivateFiles.root.join('contest_files', 'results', "#{id}.pdf")
  end

  def refresh_results_pdf
    contest = self
    html = ApplicationController.render(template: results_template, formats: [:html],
                                        locals: { contest: contest }, layout: false)
    pdf = render_pdf(html)
    FileUtils.mkdir_p(results_location.dirname, mode: 0o700)
    Tempfile.create('results', results_location.dirname, binmode: true) do |file|
      file.write(pdf)
      file.close
      File.rename(file.path, results_location)
    end
    pdf
  end

  # KTOM REVIEW 3.7.1
  def render_pdf(html)
    tools = ENV.fetch('KTOM_TOOLS', File.join(Dir.home, 'codex-ws'))
    python = File.join(tools, 'browser-51/runtime/venv/bin/python')
    data, _, status = Open3.capture3(python, '-I', Rails.root.join('bin/results-pdf').to_s,
                                    stdin_data: html, binmode: true)
    raise IOError unless status.success? && data.start_with?('%PDF-')

    data
  end

  # KTOM REVIEW 3.7.1
  def submissions_location
    PrivateFiles.root.join('contest_files', 'submissions', "kontes#{id}")
  end

  def reports_location
    PrivateFiles.root.join('contest_files', 'reports', id.to_s)
  end

  private def results_template
    # KTOM REVIEW 3.7.1
    'contests/download_results'
  end
end
