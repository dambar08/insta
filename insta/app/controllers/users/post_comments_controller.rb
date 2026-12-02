# frozen_string_literal: true

module Users
  class PostCommentsController < ApplicationController
    before_action :set_post, only: [:create, :reply]
    before_action :ensure_post_visible, only: [:create, :reply]

    def create
      return head :forbidden unless @post.allow_comments?

      @comment = @post.comments.build(comment_params)
      @comment.account = current_account
      save_comment
    end

    def reply
      return head :forbidden unless @post.allow_comments?

      parent = @post.comments.where(parent_comment_id: nil).find(params[:comment_id])
      @comment = @post.comments.build(comment_params)
      @comment.account = current_account
      @comment.parent_comment = parent
      save_comment
    end

    def destroy
      comment = Comment.find(params[:id])
      return head :not_found unless comment.account == current_account

      comment.destroy!
      redirect_back fallback_location: users_app_root_path, notice: t("flash.users.comments.deleted")
    end

    private

    def set_post
      @post = Post.find(params[:post_id])
    end

    def ensure_post_visible
      head :not_found unless @post.visible_to?(current_account)
    end

    def comment_params
      params.require(:comment).permit(:caption)
    end

    def save_comment
      if @comment.save
        redirect_back fallback_location: users_app_root_path, notice: t("flash.users.comments.created")
      else
        redirect_back fallback_location: users_app_root_path, alert: @comment.errors.full_messages.to_sentence
      end
    end
  end
end
