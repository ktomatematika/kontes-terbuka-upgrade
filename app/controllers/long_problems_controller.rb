# frozen_string_literal: true

class LongProblemsController < ApplicationController
  # KTOM REVIEW 3.5.1 | Edit problems in their contest
  load_resource except: :destroy_on_contest
  authorize_resource except: :destroy_on_contest

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  contest_actions = %i[create destroy_on_contest]
  before_action :load_contest, except: contest_actions

  def create
    # KTOM REVIEW 3.5.1
    @contest = Contest.find(params[:contest_id])
    @long_problem.contest = @contest
    if @long_problem.save
      flash[:notice] = 'Long Problem terbuat!'
    else
      flash[:alert] = 'Long Problem gagal terbuat!'
    end
    redirect_to admin_contest_path(@contest)
  end

  def edit; end

  def update
    # KTOM REVIEW 3.5.1
    if @long_problem.update(long_problem_params)
      redirect_to admin_contest_path(@contest)
    else
      flash.now[:alert] = 'Esai gagal diupdate!'
      render 'edit', status: :unprocessable_entity
    end
  end

  def destroy
    @long_problem.destroy
    Ajat.info "long_prob_destroyed|contest:#{@contest.id}|" \
    "id:#{params[:id]}"
    redirect_to admin_contest_path(@contest)
  end

  def download_submissions
    # KTOM REVIEW 3.5.1
    send_data @long_problem.compress_submissions, filename: "no#{@long_problem.problem_no}.zip", type: 'application/zip'
  rescue Errno::ENOENT
    head :not_found
  end

  def autofill
    # KTOM REVIEW 3.5.1
    @long_problem.with_lock { @long_problem.autofill }
    redirect_to long_problem_long_submissions_path(@long_problem),
                notice: 'Sulap selesai!'
  end

  def upload_report
    # KTOM REVIEW 3.5.1
    @long_problem.with_lock do
      @long_problem.store_file(:report, report_params[:report], %w[application/pdf application/zip])
    end
    flash[:notice] = 'Laporan telah diupload!'
    redirect_to long_problem_long_submissions_path(@long_problem)
  rescue PrivateFiles::Invalid
    head :unprocessable_entity
  end

  def destroy_on_contest
    # KTOM REVIEW 3.5.1
    @contest = Contest.find(params[:contest_id])
    authorize! :clear_long, @contest
    @contest.with_lock do
      return head :conflict if @contest.started? || @contest.user_contests.exists?

      @contest.long_problems.destroy_all
    end
    Ajat.info "problems_removed|contest:#{@contest.id}|actor:#{current_user.id}|kind:clear_long"
    redirect_to admin_contest_path(@contest), notice: 'Bagian B hancur!'
  end

  private def long_problem_params
    # KTOM REVIEW 3.5.1
    allowed = params.require(:long_problem).permit(:problem_no, :statement, :start_time, :end_time,
                                                     :max_score)
    %i[start_time end_time].each do |param|
      allowed[param] = nil if params[:long_problem]["#{param}_is_nil"] == '1'
    end
    allowed
  end

  private def report_params
    params.require(:long_problem).permit(:report)
  end

  private def load_contest
    @contest = @long_problem.contest
  end
end
