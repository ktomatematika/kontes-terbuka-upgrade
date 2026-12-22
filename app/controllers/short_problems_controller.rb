# frozen_string_literal: true

class ShortProblemsController < ApplicationController
  # KTOM REVIEW 3.5.1 | Edit problems in their contest
  load_and_authorize_resource except: :destroy_on_contest

  rescue_from ActiveRecord::RecordInvalid do |error|
    redirect_to admin_contest_path(@contest), alert: error.record.errors.full_messages.join(', ')
  end

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  contest_actions = %i[create destroy_on_contest]
  before_action :load_contest, except: contest_actions

  def create
    # KTOM REVIEW 3.5.1
    @contest = Contest.find(params[:contest_id])
    @short_problem.contest = @contest
    @short_problem.save!
    redirect_to admin_contest_path(@contest), notice: 'Short Problem terbuat!'
  end

  def edit; end

  def update
    # KTOM REVIEW 3.5.1
    if @short_problem.update(short_problem_params)
      redirect_to admin_contest_path(@contest), notice: 'Short Problem terubah!'
    else
      render 'edit', status: :unprocessable_entity
    end
  end

  def destroy
    @short_problem.destroy
    Ajat.info "short_prob_destroyed|contest:#{params[:contest_id]}|" \
    "id:#{params[:id]}"
    redirect_to admin_contest_path(@contest), notice: 'Short Problem hancur!'
  end

  def destroy_on_contest
    # KTOM REVIEW 3.5.1
    @contest = Contest.find(params[:contest_id])
    authorize! :clear_short, @contest
    @contest.with_lock do
      return head :conflict if @contest.started? || @contest.user_contests.exists?

      @contest.short_problems.destroy_all
    end
    Ajat.info "problems_removed|contest:#{@contest.id}|actor:#{current_user.id}|kind:clear_short"
    redirect_to admin_contest_path(@contest), notice: 'Bagian A hancur!'
  end

  private def short_problem_params
    # KTOM REVIEW 3.5.1
    allowed = params.require(:short_problem).permit(:problem_no, :statement, :start_time, :end_time,
                                                     :answer, :correct_score, :wrong_score, :empty_score)
    %i[start_time end_time].each do |param|
      allowed[param] = nil if params[:short_problem]["#{param}_is_nil"] == '1'
    end
    allowed
  end

  private def load_contest
    @contest = @short_problem.contest
  end
end
