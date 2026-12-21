class LongProblemsController < ApplicationController
  include ProblemManagement
  load_and_authorize_resource param_method: :problem_params

  def upload_report
    @long_problem.with_lock do
      @long_problem.store_file(:report, params.require(:long_problem)[:report], %w[application/pdf application/zip])
    end
    redirect_to long_problem_long_submissions_path(@long_problem), notice: 'Laporan telah diupload!'
  rescue PrivateFiles::Invalid
    head :unprocessable_entity
  end

  def download_submissions
    paths = @long_problem.submission_pages.includes(long_submission: :long_problem).map(&:path)
    send_data ZipFileGenerator.new(paths).write, filename: "no#{@long_problem.problem_no}.zip", type: 'application/zip'
  rescue Errno::ENOENT
    head :not_found
  end

  def autofill
    @long_problem.with_lock { @long_problem.autofill }
    redirect_to long_problem_long_submissions_path(@long_problem)
  end

  private def problem
    @long_problem
  end

  private def problem_params
    allowed = params.require(:long_problem).permit(:problem_no, :statement, :start_time, :end_time,
                                                     :max_score)
    %i[start_time end_time].each do |field|
      allowed[field] = nil if params[:long_problem]["#{field}_is_nil"] == '1'
    end
    allowed
  end
end
