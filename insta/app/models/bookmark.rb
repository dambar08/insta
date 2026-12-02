# == Schema Information
#
# Table name: bookmarks
#
#  id                :bigint           not null, primary key
#  accountable_type  :string           not null
#  bookmarkable_type :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  accountable_id    :bigint           not null
#  bookmarkable_id   :bigint           not null
#
# Indexes
#
#  idx_on_accountable_id_accountable_type_bookmarkable_b1439e43fb  (accountable_id,accountable_type,bookmarkable_id,bookmarkable_type) UNIQUE
#  index_bookmarks_on_accountable                                  (accountable_type,accountable_id)
#  index_bookmarks_on_accountable_id_and_accountable_type          (accountable_id,accountable_type)
#  index_bookmarks_on_bookmarkable                                 (bookmarkable_type,bookmarkable_id)
#  index_bookmarks_on_bookmarkable_id_and_bookmarkable_type        (bookmarkable_id,bookmarkable_type)
#  index_bookmarks_on_created_at                                   (created_at)
#
class Bookmark < ApplicationRecord
  belongs_to :bookmarkable, polymorphic: true
  belongs_to :accountable, polymorphic: true

  validates :accountable_type, inclusion: { in: ["Account"] }
  validates :bookmarkable_type, inclusion: { in: ["Post"] }
  validates :bookmarkable_id, uniqueness: { scope: [:accountable_id, :accountable_type, :bookmarkable_type] }
  validate :bookmarkable_is_visible_to_account

  private

  def bookmarkable_is_visible_to_account
    return unless accountable.is_a?(Account) && bookmarkable.is_a?(Post)

    errors.add(:bookmarkable, :invalid) unless bookmarkable.visible_to?(accountable)
  end
end
