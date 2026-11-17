# frozen_string_literal: true

require "time"

module Users
  class PurgeDeletedAccountJob < ApplicationJob
    def perform(user_id, requested_at)
      requested_at = Time.iso8601(requested_at)
      user = User.find_by(id: user_id)
      return unless user

      user.with_lock do
        return unless user.deleted_at == requested_at
        return if user.deleted_at > User::DELETION_GRACE_PERIOD.ago

        purge_comments(user.account)
        user.destroy!
      end
    end

    private

    def purge_comments(account)
      return unless account

      authored_comments = Comment.with_deleted.where(account_id: account.id)
      post_comments = Comment.with_deleted.where(
        commentable_type: "Post",
        commentable_id: account.posts.select(:id),
      )
      authored_comments.or(post_comments).delete_all
    end
  end
end
