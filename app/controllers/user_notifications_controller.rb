class UserNotificationsController < ApplicationController
  UNSUBSCRIBE = %i[unsubscribe_from_all_notifications unsubscribe_from_one_notification].freeze
  skip_before_action :require_login, only: UNSUBSCRIBE
  before_action :require_owner, except: UNSUBSCRIBE

  def index
    @subscriptions = current_user.user_notifications.pluck(:notification_id)
  end

  def create
    current_user.user_notifications.find_or_create_by!(notification: Notification.find(params[:notification_id]))
    redirect_to user_user_notifications_path(current_user)
  end

  def delete
    notification = Notification.find(params.require(:notification_id).to_s)
    current_user.user_notifications.where(notification: notification).destroy_all
    redirect_to user_user_notifications_path(current_user)
  end

  def unsubscribe_from_all_notifications
    subscription&.user&.user_notifications&.destroy_all
    redirect_to root_path, alert: 'Anda sudah tidak berlangganan email KTOM.'
  end

  def unsubscribe_from_one_notification
    subscription&.destroy!
    redirect_to root_path, alert: 'Anda telah mematikan notifikasi ini.'
  end

  private

  def require_owner
    head :forbidden unless current_user.id == params[:user_id].to_i && !masq_username
  end

  def subscription
    return if params[:token].blank?

    UserNotification.find_by(user_id: params[:user_id].to_i, token: params[:token])
  end
end
