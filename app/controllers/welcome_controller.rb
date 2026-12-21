class WelcomeController < ApplicationController
  skip_before_action :require_login

  def index
    redirect_to current_user ? user_path(current_user) : sign_users_path
  end

  def sign
    redirect_to root_path if current_user
  end
end
