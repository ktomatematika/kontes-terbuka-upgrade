# frozen_string_literal: true

class UserNotificationsController < ApplicationController
  # KTOM REVIEW 3.8.2 | Manage subscriptions
  UNSUBSCRIBE = %i[unsubscribe_from_all_notifications unsubscribe_from_one_notification].freeze
  skip_before_action :require_login, only: UNSUBSCRIBE
  before_action :require_owner, except: UNSUBSCRIBE

  def index
    @user = User.find(params[:user_id])
    # KTOM REVIEW 3.8.2
    @subscriptions = @user.user_notifications.pluck(:notification_id)
  end

  def create
    current_user.user_notifications.find_or_create_by!(notification: Notification.find(params.require(:notification_id).to_s))
    preference_saved
  end

  def delete
    # KTOM REVIEW 3.8.2
    notification = Notification.find(params.require(:notification_id).to_s)
    current_user.user_notifications.where(notification: notification).destroy_all
    preference_saved
  end

  def unsubscribe_from_all_notifications
    # KTOM REVIEW 3.8.2
    user_notification = subscription
    if user_notification.present?
      user_notifications = UserNotification.where(user_id: user_notification.user_id)
      user_notifications.each(&:destroy!)
    end
    redirect_to root_path, alert: 'Anda sudah tidak berlangganan email KTOM.'
  end

  def unsubscribe_from_one_notification
    # KTOM REVIEW 3.8.2
    user_notification = subscription
    user_notification.destroy! if user_notification.present?
    redirect_to root_path, alert: 'Anda telah mematikan notifikasi ini.'
  end

  private

  def preference_saved
    respond_to do |format|
      format.html { redirect_to user_user_notifications_path(current_user), status: :see_other }
      format.json { head :no_content }
    end
  end

  def require_owner
    head :forbidden unless can?(action_name.to_sym, UserNotification.new(user_id: params[:user_id].to_i))
  end

  def subscription
    return if params[:token].blank?

    UserNotification.find_by(user_id: params[:user_id].to_i, token: params[:token])
  end
end
