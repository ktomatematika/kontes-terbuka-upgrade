# frozen_string_literal: true

class AboutUsersController < ApplicationController
  # KTOM REVIEW 3.9.1 | Manage committee portraits
  before_action do
    @user = User.find(params[:user_id])
    @about_user = @user.about_user || @user.build_about_user
    authorize! action_name.to_sym, @about_user
  end

  rescue_from CanCan::AccessDenied do
    head :forbidden
  end
  rescue_from ActiveRecord::RecordInvalid, PrivateFiles::Invalid do
    head :unprocessable_entity
  end

  def create
    # KTOM REVIEW 3.9.1
    @user.with_lock do
      return head :conflict if AboutUser.exists?(user_id: @user.id)

      save_profile
    end
  end

  def edit; end

  def update
    return head :not_found unless @about_user.persisted?

    @about_user.with_lock { save_profile }
  end

  def image
    path = @about_user.file_path(:image)
    return head :not_found unless path&.file?

    send_file path.to_s, type: @about_user.image_content_type, disposition: 'inline'
  end

  def destroy
    @about_user.destroy!
    redirect_to user_path(@user)
  end

  # KTOM REVIEW 3.9.1
  private def save_profile
    fields = about_user_params
    raise PrivateFiles::Invalid unless fields[:image] || @about_user.image_file_name

    @about_user.update!(fields.permit(:name, :description, :is_alumni))
    @about_user.update_image!(fields[:image]) if fields[:image]
    redirect_to user_path(@user)
  end

  private def about_user_params
    params.require(:about_user).permit(:name, :description, :is_alumni, :image)
  end
end
