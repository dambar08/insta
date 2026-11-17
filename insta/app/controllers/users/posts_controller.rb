# frozen_string_literal: true

module Users
  class PostsController < ApplicationController
    before_action :set_post, only: [:like, :unlike]
    before_action :ensure_post_visible, only: [:like, :unlike]

    def index
      @pagy, @reels = pagy(Post.includes(:account).order(created_at: :desc), items: 5)

      respond_to do |format|
        format.html
        format.turbo_stream
      end
    end

    def create
    end

    def update
    end

    def destroy
    end

    def like
      @post.post_likes.find_or_create_by!(account: current_account)
      redirect_back fallback_location: users_app_root_path, notice: t("flash.users.posts.liked")
    end

    def unlike
      @post.post_likes.where(account: current_account).destroy_all
      redirect_back fallback_location: users_app_root_path, notice: t("flash.users.posts.unliked")
    end

    def search
    end

    private

    def set_post
      @post = Post.find(params[:id])
    end

    def ensure_post_visible
      blocked = AccountBlock.exists?(blocker: @post.account, blocked: current_account) ||
        AccountBlock.exists?(blocker: current_account, blocked: @post.account)
      private_and_unapproved = @post.account.private_account &&
        @post.account != current_account && !current_account.following?(@post.account)

      head :not_found if blocked || private_and_unapproved
    end
  end
end
