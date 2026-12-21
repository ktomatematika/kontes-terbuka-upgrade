# frozen_string_literal: true

class UserContestsController < ApplicationController
  before_action do
    @contest = Contest.find(params[:contest_id])
    @user_contest = UserContest.find_or_initialize_by(contest: @contest, user: current_user)
    authorize! action_name.to_sym, @user_contest
    head :forbidden unless @contest.currently_in_contest?
  end

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end

  def new; end

  def create
    UserContest.find_or_create_by!(user: current_user, contest: @contest)
    redirect_to contest_path(@contest)
  end
end
