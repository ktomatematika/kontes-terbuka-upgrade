# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id              :integer          not null, primary key
#  username        :string           not null
#  email           :string           not null
#  hashed_password :string           not null
#  fullname        :string           not null
#  school          :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  salt            :string           not null
#  auth_token      :string           not null
#  province_id     :integer
#  status_id       :integer
#  color_id        :integer          default(1), not null
#  timezone        :string           default("WIB"), not null
#  verification    :string
#  enabled         :boolean          default(FALSE), not null
#  tries           :integer          default(0), not null
#  referrer_id     :integer
#
# Indexes
#
#  index_users_on_auth_token    (auth_token) UNIQUE
#  index_users_on_color_id      (color_id)
#  index_users_on_email         (email) UNIQUE
#  index_users_on_province_id   (province_id)
#  index_users_on_referrer_id   (referrer_id)
#  index_users_on_status_id     (status_id)
#  index_users_on_username      (username) UNIQUE
#  index_users_on_username_gin  (username) USING gin
#  index_users_on_verification  (verification) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (color_id => colors.id) ON DELETE => nullify
#  fk_rails_...  (province_id => provinces.id) ON DELETE => nullify
#  fk_rails_...  (status_id => statuses.id) ON DELETE => nullify
#
class User < ActiveRecord::Base
  has_one :about_user, dependent: :destroy
  has_many :user_contests
  has_many :contests, through: :user_contests
  include UserPasswordVerification
  rolify before_add: :before_add_method

  attr_accessor :password, :osn

  belongs_to :province, optional: true
  belongs_to :status, optional: true
  belongs_to :color
  belongs_to :referrer, optional: true
  has_many :user_notifications
  has_many :notifications, through: :user_notifications

  before_validation(on: :create) do
    generate_token(:auth_token)
    generate_token(:verification)
    self.timezone = province&.timezone || 'WIB'
  end
  before_validation { self.username = username&.downcase }
  before_save :encrypt_password, unless: -> { password.nil? }
  after_save :clear_password
  after_create { add_role(:veteran) if osn == '1' }

  validates :username, length: { in: 6..20 }, uniqueness: true,
                       format: { with: /\A[a-zA-Z0-9]+\z/ }
  validates :email, uniqueness: true, format: { with: /\A[^@\s]+@[^@\s]+\z/ }
  validates :fullname, :school, presence: true
  validates :province, :status, presence: true, on: :create
  validates :province, presence: true, if: :will_save_change_to_province_id?
  validates :status, presence: true, if: :will_save_change_to_status_id?
  validates :referrer, presence: true, if: -> { referrer_id.present? && will_save_change_to_referrer_id? }
  validates :tries, numericality: { greater_than_or_equal_to: 0 }
  validates :terms_of_service, acceptance: { allow_nil: false }, on: :create
  validates :password, presence: true, confirmation: true, length: { minimum: 6 },
                       if: :setting_password?
  validates :password_confirmation, presence: true, if: :setting_password?
  validate { errors.add(:password, 'maksimal 72 byte') if password && (!password.is_a?(String) || password.bytesize > 72) }

  def global_role?(name)
    roles.any? { |role| role.global? && role.name == name.to_s }
  end

  def before_add_method(role)
    return if Role.admins.exclude?(role.name) || global_role?(:panitia)

    raise 'User is not panitia! Run `User.find(your_id).add_role :panitia` first.'
  end

  def self.time_zone_set
    %w[WIB WITA WIT]
  end

  validates :timezone, presence: true,
                       inclusion: { in: time_zone_set, message: 'Zona waktu tidak tersedia' }

  def to_s
    username
  end

  def to_param
    "#{id}-#{username.downcase}"
  end

  def self.get_user(username_or_email)
    return unless username_or_email.is_a?(String) && username_or_email.present?

    find_by(username: username_or_email.downcase) || find_by(email: username_or_email)
  end

  private def setting_password?
    new_record? || !password.nil?
  end

  has_many :point_transactions

  def point
    point_transactions.sum(:point)
  end
end
