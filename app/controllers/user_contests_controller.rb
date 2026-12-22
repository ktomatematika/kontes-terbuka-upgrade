# frozen_string_literal: true

class UserContestsController < ApplicationController
  # KTOM REVIEW 3.4.2 | Enroll participants
  before_action only: %i[new create] do
    @contest = Contest.find(params[:contest_id])
    authorize! action_name.to_sym, UserContest.new(contest: @contest, user: current_user)
    head :forbidden unless @contest.currently_in_contest?
  end

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def new
    @user_contest = UserContest.find_or_initialize_by(contest: @contest,
                                                      user: current_user)
  end

  def create
    # KTOM REVIEW 3.4.2
    UserContest.find_or_create_by!(user: current_user, contest: @contest)
    redirect_to contest_path(@contest)
  end

  def download_certificates_data
    @contest = Contest.find(params[:contest_id])
    authorize! :admin, @contest
    @user_contests = @contest.results.includes(:user, :feedback_answers)
    export_csv('Sertifikat')
  end
end
