# frozen_string_literal: true

class WelcomeController < ApplicationController
  skip_before_action :require_login

  def index
    redirect_to home_path if current_user
    @next_contest = Contest.next_contest
  end

  # KTOM REVIEW 3.9.2 | Render public and account pages
  def sign
    redirect_to root_path if current_user
  end
end
