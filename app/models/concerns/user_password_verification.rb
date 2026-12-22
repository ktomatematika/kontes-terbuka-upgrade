# frozen_string_literal: true

module UserPasswordVerification
  extend ActiveSupport::Concern

  # KTOM REVIEW 3.2.2 | Verify users and reset passwords
  MAX_TRIES = 10
  VERIFY_TIME = 8.hours
  VERIFY_TIME_INDO = '8 jam'
  RESET_TIME = 1.hour

  def authenticate(password)
    # KTOM REVIEW 3.2.2
    return false unless password.is_a?(String) && password.present?

    ActiveSupport::SecurityUtils.secure_compare(hashed_password, BCrypt::Engine.hash_secret(password, salt))
  end

  def send_verify_email
    return if enabled? || verification.blank? || verification_expired?

    Mailgun.deliver(self, :send_verify_email, verification)
    ContestJob.schedule_expiry(self)
  end

  def verification_expired?
    created_at + VERIFY_TIME <= Time.current
  end

  def destroy_if_unverified
    with_lock { destroy! if !enabled? && verification_expired? }
  end

  def enable
    update!(enabled: true, verification: nil)
    Notification.find_each do |n|
      UserNotification.find_or_create_by!(user: self, notification: n)
    end
  end

  # Callers hold the row lock while checking state and consuming a link.
  def self.reset_verifier
    ActiveSupport::MessageVerifier.new(
      Rails.application.key_generator.generate_key('ktom/account/reset'),
      digest: 'SHA256', serializer: JSON, url_safe: true
    )
  end

  class_methods do
    def from_reset_link(link)
      return unless link.is_a?(String) && link.present?

      token = UserPasswordVerification.reset_verifier.verified(link, purpose: :password_reset)
      find_by(enabled: true, verification: token) if token.present?
    end
  end

  def reset_password
    generate_token(:verification)
    # KTOM REVIEW 3.2.2
    generate_token(:auth_token)
    save!
    deliver_reset_link
  end

  private def deliver_reset_link
    link = UserPasswordVerification.reset_verifier.generate(
      verification, expires_in: RESET_TIME, purpose: :password_reset
    )
    ActiveRecord.after_all_transactions_commit do
      Mailgun.deliver(self, :reset_password, link)
    end
  end

  def wrong_password_process
    # KTOM REVIEW 3.2.2
    self.tries += 1
    if tries >= MAX_TRIES
      reset_password
      true
    else
      save!
      false
    end
  end

  def rotate_auth_token!
    generate_token(:auth_token)
    save!
  end

  def update_by_admin(attributes)
    assign_attributes(attributes)
    self.username = username&.downcase
    return save unless will_save_change_to_username? || will_save_change_to_email?

    generate_token(:auth_token)
    generate_token(:verification) if !enabled? || verification.present?
    return false unless save

    if !enabled?
      ActiveRecord.after_all_transactions_commit { send_verify_email }
    elsif verification.present?
      deliver_reset_link
    end
    true
  end

  def replace_password(new_password, confirmation)
    return false unless new_password.is_a?(String) && confirmation.is_a?(String)

    self.password = new_password
    self.password_confirmation = confirmation
    self.verification = nil
    self.tries = 0
    generate_token(:auth_token)
    save
  end

  private def encrypt_password
    self.salt = BCrypt::Engine.generate_salt
    self.hashed_password = BCrypt::Engine.hash_secret(password, salt)
  end

  private def clear_password
    # KTOM REVIEW 3.2.2
    self.password = self.password_confirmation = nil
  end

  private def generate_token(column)
    loop do
      self[column] = SecureRandom.urlsafe_base64
      break unless User.exists?(column => self[column])
    end
  end
end
