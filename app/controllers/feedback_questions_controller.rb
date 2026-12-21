class FeedbackQuestionsController < ApplicationController
  def create
    @contest = Contest.find(params[:contest_id])
    authorize! :update, @contest
    @contest.feedback_questions.create!(params.require(:feedback_question).permit(:question))
    redirect_to admin_contest_path(@contest)
  rescue CanCan::AccessDenied
    head :forbidden
  rescue ActiveRecord::RecordInvalid
    head :unprocessable_entity
  end
end
