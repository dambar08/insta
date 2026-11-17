# frozen_string_literal: true

class PostLike < ApplicationRecord
  belongs_to :account
  belongs_to :post, counter_cache: :likes_count

  validates :post_id, uniqueness: { scope: :account_id }
end
