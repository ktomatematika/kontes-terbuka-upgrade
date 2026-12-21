class FeedbackQuestionsController < ApplicationController
  around_action :lock_contest
  before_action :require_editable
  before_action :load_question, only: %i[edit update destroy]
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end
  rescue_from ActiveRecord::RecordInvalid do
    head :unprocessable_entity
  end

  def create
    @contest.feedback_questions.create!(question_params)
    finish
  end

  def edit; end

  def update
    @question.update!(question_params)
    finish
  end

  def destroy
    @question.destroy!
    finish
  end

  def copy_across_contests
    source = Contest.find(params[:other_contest_id])
    return head :unprocessable_entity if source == @contest

    source.feedback_questions.order(:id).pluck(:question).each do |question|
      @contest.feedback_questions.find_or_create_by!(question: question)
    end
    finish
  end

  def destroy_on_contest
    @contest.feedback_questions.destroy_all
    finish
  end

  private

  def lock_contest
    @contest = Contest.find(params[:contest_id])
    authorize! :update, @contest
    @contest.with_lock { yield }
  end

  def require_editable
    head :conflict if @contest.result_released || FeedbackAnswer.where(feedback_question_id: @contest.feedback_questions.select(:id)).exists?
  end

  def load_question
    @question = @contest.feedback_questions.find(params[:id])
  end

  def question_params
    params.require(:feedback_question).permit(:question)
  end

  def finish
    Ajat.info "feedback_questions|action:#{action_name}|contest_id:#{@contest.id}|user_id:#{current_user.id}"
    redirect_to admin_contest_path(@contest)
  end
end
