# frozen_string_literal: true

module Users
  class PostsController < ApplicationController
    before_action :set_post, only: [:edit, :update, :destroy, :like, :unlike]
    before_action :ensure_post_visible, only: [:like, :unlike]
    before_action :ensure_post_owner, only: [:edit, :update, :destroy]

    def index
      @pagy, @reels = pagy(Post.includes(:account).order(created_at: :desc), items: 5)

      respond_to do |format|
        format.html
        format.turbo_stream
      end
    end

    def new
      @post = current_account.posts.new
    end

    def edit
    end

    def create
      attributes = post_params.to_h
      attachments = attributes.delete("attachments")
      @post = current_account.posts.new(attributes)
      assign_attachments(@post, attachments)

      if @post.save
        redirect_to users_app_root_path, notice: t("flash.users.posts.created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      attributes = post_params.to_h
      attachments = attributes.delete("attachments")
      assign_attachments(@post, attachments)

      if @post.update(attributes)
        redirect_to users_app_root_path, notice: t("flash.users.posts.updated")
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @post.destroy!
      redirect_to users_app_root_path, status: :see_other, notice: t("flash.users.posts.deleted")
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
      @post = Post.find_by(id: params[:id])
      head :not_found unless @post
    end

    def ensure_post_visible
      head :not_found unless @post.visible_to?(current_account)
    end

    def ensure_post_owner
      head :not_found unless @post.account == current_account
    end

    def post_params
      params.require(:post).permit(:caption, :allow_comment, attachments: [])
    end

    def assign_attachments(post, attachments)
      Array(attachments).each do |attachment|
        post.assets.build(attachment: attachment)
      end
    end
  end
end
