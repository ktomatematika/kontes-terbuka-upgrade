# frozen_string_literal: true

class FeedbackQuestionsController < ApplicationController
  # KTOM REVIEW 3.6.2 | Maintain feedback questions
  around_action :load_contest
  before_action :require_editable
  before_action :load_question, only: %i[edit update destroy]
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end
  rescue_from ActiveRecord::RecordInvalid do
    head :unprocessable_entity
  end

  def create
    # KTOM REVIEW 3.6.2
    @contest.feedback_questions.create!(feedback_question_params)
    redirect_to admin_contest_path @contest
  end

  def destroy
    @feedback_question.destroy
    Ajat.info "feedback_q_destroyed|cid:#{@contest.id}|id:#{params[:id]}"
    redirect_to admin_contest_path @contest
  end

  def edit; end

  def update
    if @feedback_question.update(feedback_question_params)
      redirect_to admin_contest_path @contest
    else
      # KTOM REVIEW 3.6.2
      flash.now[:alert] = 'FQ gagal diupdate!'
      render 'edit', status: :unprocessable_entity
    end
  end

  def copy_across_contests
    # KTOM REVIEW 3.6.2
    source = Contest.find(params[:other_contest_id])
    return head :unprocessable_entity if source == @contest

    source.feedback_questions.pluck(:question)
           .each do |q|
      FeedbackQuestion.find_or_create_by!(contest: @contest, question: q)
    end
    redirect_to admin_contest_path(@contest), notice: 'FQ berhasil dicopy!'
  end

  def destroy_on_contest
    @contest.feedback_questions.destroy_all
    redirect_to admin_contest_path(@contest),
                notice: 'Pertanyaan feedback hancur!'
  end

  private def feedback_question_params
    params.require(:feedback_question).permit(:question)
  end

  private def load_contest
    # KTOM REVIEW 3.6.2
    @contest = Contest.find(params[:contest_id])
    authorize! :update, @contest
    @contest.with_lock { yield }
  end

  private def require_editable
    head :conflict if @contest.feedback_locked?
  end

  private def load_question
    @feedback_question = @contest.feedback_questions.find(params[:id])
  end
end
