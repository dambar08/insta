# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  confirmation_sent_at   :datetime
#  confirmation_token     :string
#  confirmed_at           :datetime
#  current_sign_in_at     :datetime
#  current_sign_in_ip     :string
#  deleted_at             :datetime
#  dob                    :date
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  failed_attempts        :integer          default(0), not null
#  last_sign_in_at        :datetime
#  last_sign_in_ip        :string
#  locked_at              :datetime
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  sign_in_count          :integer          default(0), not null
#  unconfirmed_email      :string
#  unlock_token           :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token    (confirmation_token) UNIQUE
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_unlock_token          (unlock_token) UNIQUE
#
class User < ApplicationRecord
  DELETION_GRACE_PERIOD = 30.days

  rolify strict: true
  # has_paper_trail versions: { class_name: "UserVersion" }
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable, :confirmable, :lockable, :timeoutable, :trackable

  has_one :account, inverse_of: :user, dependent: :destroy
  has_many :ahoy_events, class_name: "Ahoy::Event", dependent: :delete_all
  has_many :ahoy_visits, class_name: "Ahoy::Visit", dependent: :delete_all
  has_many :access_grants, class_name: "Doorkeeper::AccessGrant", foreign_key: :resource_owner_id, dependent: :delete_all # or :destroy if you need callbacks
  has_many :access_tokens, class_name: "Doorkeeper::AccessToken", foreign_key: :resource_owner_id, dependent: :delete_all # or :destroy if you need callbacks

  delegate :username, to: :account
  accepts_nested_attributes_for :account

  after_create_commit :create_account, unless: -> { account.present? }
  after_create_commit :send_welcome_notification

  # has_many :folowings, through: :follows
  def age
    return unless dob

    @age ||= ((Time.zone.now - dob.to_time) / 1.year.seconds).floor
  end

  def request_deletion!
    with_lock do
      return false if deleted_at.present?

      requested_at = Time.current
      update!(deleted_at: requested_at)
      Users::PurgeDeletedAccountJob
        .set(wait_until: requested_at + DELETION_GRACE_PERIOD)
        .perform_later(id, requested_at.iso8601(6))
    end
    true
  end

  def cancel_deletion!
    with_lock do
      return false if deleted_at.blank?
      return false if deleted_at <= DELETION_GRACE_PERIOD.ago

      update!(deleted_at: nil)
    end
    true
  end

  private

  def send_welcome_notification
  end
end
