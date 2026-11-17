module Users
  class AccountsController < ApplicationController
    def show
      @follower_count = current_account.followers_count
      @follow_count = current_account.follow_count
    end

    def blocked_accounts
      @blocked_accounts = current_account.blocker_blocks.includes(:blocked).map(&:blocked)
    end

    def close_friends
      @close_friends = current_account.close_friends.order(:username)
    end

    def bookmarks
      @pagy, @bookmarks = pagy(current_account.bookmarks)
    end

    def followers
      @pagy, @followers = pagy(current_account.follower_accounts)
      respond_to do |format|
        format.turbo_stream
        format.html
      end
    end

    def followings
      @pagy, @followings = pagy(current_account.following_accounts)
      respond_to do |format|
        format.turbo_stream
        format.html
      end
    end

    def export
      send_data JSON.pretty_generate(account_export_data),
        filename: "insta-account-#{current_account.username}-#{Date.current.iso8601}.json",
        type: "application/json",
        disposition: "attachment"
    end

    def request_deletion
      password = params[:current_password]
      unless password.is_a?(String) && current_user.valid_password?(password)
        redirect_to users_settings_path, alert: t("flash.users.account_deletion.invalid_password")
        return
      end

      current_user.request_deletion!
      redirect_to deletion_pending_users_account_path, notice: t("flash.users.account_deletion.requested")
    end

    def deletion_pending
      return redirect_to users_settings_path unless current_user.deleted_at?

      @purge_date = current_user.deleted_at + User::DELETION_GRACE_PERIOD
      @can_cancel_deletion = current_user.deleted_at > User::DELETION_GRACE_PERIOD.ago
    end

    def cancel_deletion
      unless current_user.cancel_deletion!
        destination = current_user.deleted_at? ? deletion_pending_users_account_path : users_settings_path
        message = current_user.deleted_at? ? "window_expired" : "not_pending"
        return redirect_to destination, alert: t("flash.users.account_deletion.#{message}")
      end

      redirect_to users_app_root_path, notice: t("flash.users.account_deletion.canceled")
    end

    private

    def account_export_data
      account = current_account
      {
        exported_at: Time.current.iso8601,
        user: {
          email: current_user.email,
          created_at: current_user.created_at,
        },
        account: account.slice(
          "username",
          "firstname",
          "lastname",
          "bio",
          "website_url",
          "private_account",
          "verified",
          "created_at",
        ),
        posts: account.posts.includes(assets: { attachment_attachment: :blob }).order(:id).map do |post|
          {
            id: post.id,
            caption: post.caption,
            allow_comments: post.allow_comments?,
            created_at: post.created_at,
            media: post.assets.map do |asset|
              blob = asset.attachment.blob if asset.attachment.attached?
              {
                id: asset.id,
                position: asset.position,
                filename: blob&.filename&.to_s,
                content_type: blob&.content_type,
                byte_size: blob&.byte_size,
              }
            end,
          }
        end,
        comments: account.comments.with_deleted.order(:id).map do |comment|
          {
            id: comment.id,
            post_id: comment.commentable_id,
            caption: comment.caption,
            parent_comment_id: comment.parent_comment_id,
            deleted_at: comment.deleted_at,
            created_at: comment.created_at,
          }
        end,
        likes: account.post_likes.order(:id).pluck(:post_id, :created_at).map do |post_id, created_at|
          { post_id: post_id, created_at: created_at }
        end,
        bookmarks: account.bookmarks.where(bookmarkable_type: "Post").order(:id).pluck(:bookmarkable_id, :created_at).map do |post_id, created_at|
          { post_id: post_id, created_at: created_at }
        end,
        followers: account.follower_accounts.order(:id).pluck(:username),
        following: account.following_accounts.order(:id).pluck(:username),
        blocked_accounts: AccountBlock.where(blocker: account).joins(:blocked).order(:blocked_id).pluck("accounts.username"),
        muted_accounts: AccountMute.where(muter: account).joins(:muted).order(:muted_id).pluck("accounts.username"),
        close_friends: account.close_friends.order(:id).pluck(:username),
      }
    end
  end
end
