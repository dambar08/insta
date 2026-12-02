# frozen_string_literal: true

# == Schema Information
#
# Table name: posts
#
#  id            :bigint           not null, primary key
#  allow_comment :boolean          default(TRUE), not null
#  caption       :string           default(""), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#
# Indexes
#
#  index_posts_on_account_id  (account_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#
class Post < ApplicationRecord
  MEDIA_COUNT_LIMIT = 10
  CAPTION_LENGTH_LIMIT = 2_200

  belongs_to :account, inverse_of: :posts
  has_many :assets, as: :viewable, dependent: :destroy
  has_many :comments, as: :commentable, inverse_of: :commentable, dependent: :destroy
  has_many :post_likes, dependent: :destroy
  has_many :bookmarks, as: :bookmarkable, dependent: :destroy

  scope :from_available_accounts, -> { joins(account: :user).where(users: { deleted_at: nil }) }

  validates :allow_comment, inclusion: { in: [true, false] }
  validates :caption, length: { maximum: CAPTION_LENGTH_LIMIT }
  validates_associated :assets
  validate :media_count_within_limit

  counter_culture :account
  def allow_comments?
    !!allow_comment
  end

  def liked_by?(account)
    post_likes.exists?(account: account)
  end

  def visible_to?(viewer)
    return false unless account.available?
    return false if viewer&.blocked_with?(account)
    return true unless account.private_account

    viewer == account || viewer&.following?(account) || false
  end

  private

  def media_count_within_limit
    errors.add(:assets, "cannot include more than #{MEDIA_COUNT_LIMIT} files") if assets.size > MEDIA_COUNT_LIMIT
  end
end
