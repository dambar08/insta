module Users
  class HomeController < ApplicationController
    def show
      @pagy, @posts = pagy(
        feed_posts,
        limit: 5,
      )
      @accounts_by_id = Account.includes(avatar_attachment: :blob)
        .where(id: @posts.map(&:account_id))
        .index_by(&:id)
      @assets_by_post_id = Asset.includes(:attachment_attachment)
        .where(viewable_type: "Post", viewable_id: @posts.map(&:id))
        .group_by(&:viewable_id)
      @liked_post_ids = current_account.post_likes.where(post_id: @posts.map(&:id)).pluck(:post_id)
      @bookmark_ids_by_post_id = current_account.bookmarks
        .where(bookmarkable_type: "Post", bookmarkable_id: @posts.map(&:id))
        .pluck(:bookmarkable_id, :id)
        .to_h
      @comments_by_post_id = Comment.where(
        commentable_type: "Post",
        commentable_id: @posts.map(&:id),
        parent_comment_id: nil,
      )
        .includes(:account, replies: :account)
        .order(:created_at)
        .group_by(&:commentable_id)

      render partial: "feed_page", layout: false if turbo_frame_request?
    end

    private

    def feed_posts
      Post.from_available_accounts.where(account_id: visible_feed_account_ids)
        .where.not(account_id: AccountBlock.where(blocker: current_account).select(:blocked_id))
        .where.not(account_id: AccountBlock.where(blocked: current_account).select(:blocker_id))
        .where.not(account_id: AccountMute.where(muter: current_account).select(:muted_id))
        .order(created_at: :desc, id: :desc)
    end

    def visible_feed_account_ids
      Account.where(id: current_account.following_accounts.select(:id))
        .or(Account.where(id: current_account.id))
        .select(:id)
    end
  end
end
