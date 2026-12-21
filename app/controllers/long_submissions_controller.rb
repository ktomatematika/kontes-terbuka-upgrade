class LongSubmissionsController < ApplicationController
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  include Grading
  before_action only: %i[mark submit_mark] do
    @long_problem = LongProblem.find(params[:long_problem_id])
    authorize! :mark, @long_problem
  end

  def mark
    @long_submissions = @long_problem.long_submissions
                                     .order(:user_contest_id)
                                     .includes(:user_contest)
    @markers = User.with_role :marker, @long_problem
    @contest = @long_problem.contest
  end

  def submit_mark
    grade_batch do |submission, val|
      feedback = "#{val[:comment]} #{val[:suggestion]}".strip
      submission.score = LongSubmission.text_to_score(val[:score]) if val[:score].present?
      submission.feedback = feedback if feedback.present?
      submission.save!
    end
    return if performed?
    redirect_to long_problem_long_submissions_path(@long_problem),
                notice: 'Nilai berhasil diupdate!'
  end

  def create
    @long_problem = LongProblem.find(params[:long_problem_id])
    entry = current_user.user_contests.find_by!(contest_id: @long_problem.contest_id)
    raise CanCan::AccessDenied unless params[:user_contest_id].to_s == entry.id.to_s

    entry.with_lock do
      @long_submission = entry.long_submissions.build(long_problem: @long_problem)
      authorize! :create, @long_submission
      @long_submission.assign_attributes(long_submission_params)
      pages = @long_submission.submission_pages
      return head :unprocessable_entity if pages.empty? || pages.map(&:page_number).uniq.size != pages.size
      return head :content_too_large if pages.sum { |p| p.submission_file_size.to_i } > 10.megabytes
      return head :conflict if entry.long_submissions.exists?(long_problem: @long_problem)
      return head :unprocessable_entity unless @long_submission.save
    end
    redirect_to @long_problem.contest, notice: 'Jawaban bagian B berhasil diupload!'
  end

  def destroy
    submission = LongSubmission.find(params[:id])
    authorize! :destroy, submission
    contest = submission.long_problem.contest
    submission.destroy!
    redirect_to contest, notice: 'Jawaban Anda berhasil dibuang!'
  end

  def download
    submission = LongSubmission.find(params[:id])
    authorize! :download, submission unless can?(:mark, submission.long_problem)
    send_data submission.compress, filename: "peserta#{submission.user_contest_id}.zip",
              type: 'application/zip', disposition: 'attachment'
  rescue Errno::ENOENT
    head :not_found
  end

  private def long_submission_params
    params.require(:long_submission).permit(submission_pages_attributes: %i[page_number submission])
  end
end
