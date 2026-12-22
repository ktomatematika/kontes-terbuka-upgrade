# frozen_string_literal: true

class ShortSubmissionsController < ApplicationController
  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def create_on_contest
    @contest = Contest.find(params[:contest_id])
    uc = current_user.user_contests.find_by!(contest: @contest)
    uc.with_lock do
      raise CanCan::AccessDenied unless uc.currently_in_contest?

      short_submission_params.each do |prob_id, answer|
        next if answer.blank?
        raise CanCan::AccessDenied unless answer.is_a?(String)

        problem = @contest.short_problems.find(prob_id)
        ss = uc.short_submissions.find_or_initialize_by(short_problem: problem)
        authorize! :update, ss
        ss.update!(answer: answer)
      end
    end

    redirect_to @contest, notice: 'Jawaban bagian A berhasil dikirimkan!'
  end

  private def short_submission_params
    params.require(:short_submission)
  end
end
