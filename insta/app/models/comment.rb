# frozen_string_literal: true

# == Schema Information
#
# Table name: comments
#
#  id               :bigint           not null, primary key
#  body_plain       :text
#  caption          :text
#  commentable_type :string
#  deleted_at       :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  commentable_id   :bigint
#
# Indexes
#
#  index_comments_on_commentable_id_and_commentable_type  (commentable_id,commentable_type)
#  index_comments_on_deleted_at                           (deleted_at)
#
class Comment < ApplicationRecord
  include PgSearch::Model
  acts_as_paranoid

  COMMENTABLE_TYPES = ["Post"].freeze
  CAPTION_LENGTH_LIMIT = 2_200

  belongs_to :commentable, polymorphic: true, inverse_of: :comments
  belongs_to :account, optional: true
  belongs_to :parent_comment, class_name: "Comment", optional: true, inverse_of: :replies
  has_many :replies, class_name: "Comment", foreign_key: :parent_comment_id, dependent: :destroy, inverse_of: :parent_comment

  validates :account, presence: true, on: :create
  validates :caption, presence: true, length: { maximum: CAPTION_LENGTH_LIMIT }
  validates :commentable_id, presence: true, if: :commentable_type
  validates :commentable_type, inclusion: { in: COMMENTABLE_TYPES }, if: :commentable_id
  validate :reply_is_for_top_level_comment

  private

  def reply_is_for_top_level_comment
    return unless parent_comment

    errors.add(:parent_comment, :invalid) if parent_comment.parent_comment_id.present?
    unless parent_comment.commentable_type == commentable_type && parent_comment.commentable_id == commentable_id
      errors.add(:parent_comment, :invalid)
    end
  end
end
