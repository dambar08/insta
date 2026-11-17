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
  belongs_to :account, inverse_of: :posts
  has_many :assets, as: :viewable, dependent: :destroy
  has_many :comments, as: :commentable, inverse_of: :commentable, dependent: :nullify
  has_many :post_likes, dependent: :destroy

  scope :from_available_accounts, -> { joins(account: :user).where(users: { deleted_at: nil }) }

  validates :allow_comment, presence: true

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
end
