# frozen_string_literal: true

class CloseFriendMembership < ApplicationRecord
  belongs_to :account, inverse_of: :close_friend_memberships
  belongs_to :close_friend, class_name: "Account", inverse_of: :close_friend_of_relationships

  validates :close_friend_id, uniqueness: { scope: :account_id }
  validate :account_cannot_add_self

  private

  def account_cannot_add_self
    errors.add(:close_friend, "cannot be yourself") if account_id == close_friend_id
  end
end
