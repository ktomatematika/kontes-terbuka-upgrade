# frozen_string_literal: true

class FeedbackAnswersController < ApplicationController
  # KTOM REVIEW 3.6.3 | Collect feedback answers
  before_action :load_contest
  before_action :require_participant, only: %i[new_on_contest create_on_contest]
  before_action :require_organizer, only: :download_on_contest

  def new_on_contest
    @feedback_questions = @contest.feedback_questions.order(:id)
  end

  def create_on_contest
    # KTOM REVIEW 3.6.3
    uc = @user_contest
    answers = feedback_params
    return head :unprocessable_entity unless answers.is_a?(ActionController::Parameters)

    @contest.with_lock do
      return head :forbidden unless @contest.result_released && !@contest.feedback_closed?

      # KTOM REVIEW 3.6.3
      uc.lock!
      answers.each_pair do |qn_id, answer|
        unless answer.is_a?(String) && qn_id.match?(/\A\d+\z/)
          raise ActionController::BadRequest
        end
        q = @contest.feedback_questions.find(qn_id)
        next if answer.empty?

        fa = FeedbackAnswer.find_or_initialize_by(feedback_question_id: q.id,
                                                    user_contest: uc)
        fa.update!(answer: answer)
      end
    end
    # KTOM REVIEW 3.6.3
    redirect_to @contest, notice: 'Feedback berhasil dikirimkan!'
  end

  def download_on_contest
    @feedback_questions = @contest.feedback_questions.order(:id)
    @feedback_matrix = @contest.feedback_answers_matrix.shuffle
    export_csv('Feedback')
  end

  private def feedback_params
    params.require(:feedback_answer)
  end

  # KTOM REVIEW 3.6.3
  private

  def load_contest
    @contest = Contest.find(params[:contest_id])
  end

  def require_participant
    return head :forbidden if masq_username

    @user_contest = current_user.user_contests.find_by(contest: @contest)
    head :forbidden unless @user_contest && @contest.result_released && !@contest.feedback_closed?
  end

  def require_organizer
    head :forbidden unless can?(:admin, @contest)
  end
end
