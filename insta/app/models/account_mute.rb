# frozen_string_literal: true

class AccountMute < ApplicationRecord
  belongs_to :muter, class_name: "Account", inverse_of: :mutes
  belongs_to :muted, class_name: "Account", inverse_of: :muted_by_relationships

  validates :muted_id, uniqueness: { scope: :muter_id }
  validate :muter_cannot_mute_self

  private

  def muter_cannot_mute_self
    errors.add(:muted, :invalid) if muter_id == muted_id
  end
end
