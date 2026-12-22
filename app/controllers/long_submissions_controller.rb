# frozen_string_literal: true

class LongSubmissionsController < ApplicationController
  # KTOM REVIEW 3.5.3 | Store long answers and pages
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  before_action only: %i[mark submit_mark] do
    @long_problem = LongProblem.find(params[:long_problem_id])
    authorize! :mark, @long_problem
  end

  def create
    # KTOM REVIEW 3.5.3
    @long_problem = LongProblem.find(params[:long_problem_id])
    manual = params[:manual] == '1'
    if manual
      authorize! :manual_upload, LongSubmission
      entry = @long_problem.contest.user_contests.find(params[:user_contest_id])
    else
      entry = current_user.user_contests.find_by!(contest_id: @long_problem.contest_id)
    end
    # KTOM REVIEW 3.5.3
    raise CanCan::AccessDenied unless params[:user_contest_id].to_s == entry.id.to_s

    entry.with_lock do
      @long_submission = entry.long_submissions.build(long_problem: @long_problem)
      return head :conflict if manual && @long_problem.contest.reload.result_released?
      authorize! :create, @long_submission unless manual
      @long_submission.assign_attributes(long_submission_params)
      pages = @long_submission.submission_pages
      return head :unprocessable_entity if pages.empty? || pages.map(&:page_number).uniq.size != pages.size
      return head :content_too_large if pages.sum { |p| p.submission_file_size.to_i } > 10.megabytes
      return head :conflict if entry.long_submissions.exists?(long_problem: @long_problem)
      return head :unprocessable_entity unless @long_submission.save
    end
    # KTOM REVIEW 3.5.3
    if manual
      Ajat.info "manual_upload|actor:#{current_user.id}|entry:#{entry.id}|problem:#{@long_problem.id}"
      return redirect_to admin_contest_path(@long_problem.contest), notice: 'Jawaban bagian B berhasil diupload!'
    end
    redirect_to @long_problem.contest, notice: 'Jawaban bagian B berhasil diupload!'
  end

  def destroy
    # KTOM REVIEW 3.5.3
    @long_submission = LongSubmission.find(params[:id])
    authorize! :destroy, @long_submission
    contest = @long_submission.long_problem.contest
    @long_submission.destroy!
    redirect_to contest, notice: 'Jawaban Anda berhasil dibuang!'
  end

  def download
    # KTOM REVIEW 3.5.3
    @long_submission = LongSubmission.find(params[:id])
    authorize! :download, @long_submission unless can?(:mark, @long_submission.long_problem)
    send_data @long_submission.compress, filename: "peserta#{@long_submission.user_contest_id}.zip",
              type: 'application/zip', disposition: 'attachment'
  rescue Errno::ENOENT
    head :not_found
  end

  def mark
    @long_submissions = @long_problem.long_submissions
                                     .order(:user_contest_id)
                                     .includes(:user_contest)
    @markers = User.with_role :marker, @long_problem
    @contest = @long_problem.contest
  end

  def submit_mark
    # KTOM REVIEW 3.5.3
    @long_problem.with_lock do
      params.require(:marking).each do |id, val|
        submission = @long_problem.long_submissions.find_by(id: id)
        raise CanCan::AccessDenied unless submission

        feedback = "#{val[:comment]} #{val[:suggestion]}".strip
        score = LongSubmission.text_to_score(val[:score]) if val[:score].present?

        # KTOM REVIEW 3.5.3
        update_hash = { score: score, feedback: feedback }
        update_hash.delete(:score) if val[:score].blank?
        update_hash.delete(:feedback) if feedback.empty?

        submission.update!(update_hash)
      end
    end
    redirect_to long_problem_long_submissions_path(@long_problem),
                notice: 'Nilai berhasil diupdate!'
  # KTOM REVIEW 3.5.3
  rescue ArgumentError, ActiveRecord::RecordInvalid
    head :unprocessable_entity
  end

  def new
    authorize! :manual_upload, LongSubmission
    @long_problem = LongProblem.find_by(contest_id: params[:contest_id],
                                        problem_no: params[:problem_no])
    return unless @long_problem

    user = User.find_by(username: params[:username])
    contest = Contest.find(params[:contest_id])
    @user_contest = UserContest.find_by(user: user, contest: contest)
    # KTOM REVIEW 3.5.3
    return unless @user_contest

    @long_submission = LongSubmission.find_or_initialize_by(
      user_contest: @user_contest, long_problem: @long_problem
    )
  end

  private def long_submission_params
    # KTOM REVIEW 3.5.3
    params.require(:long_submission).permit(
      submission_pages_attributes: %i[page_number submission]
    )
  end
end
