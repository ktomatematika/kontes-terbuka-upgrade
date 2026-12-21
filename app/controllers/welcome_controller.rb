class WelcomeController < ApplicationController
  skip_before_action :require_login

  def index
    return redirect_to home_path if current_user

    @next_contest = Contest.next_contest
  end

  def sign
    redirect_to root_path if current_user
  end
end
