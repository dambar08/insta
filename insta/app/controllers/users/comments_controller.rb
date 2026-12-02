# frozen_string_literal: true

module Users
  class CommentsController < ApplicationController
    before_action :set_comment, only: [:show, :edit, :update, :destroy]

    def index
      @comments = current_account.comments.includes(:account).order(created_at: :desc)
    end

    def show
    end

    def new
      @comment = current_account.comments.new
    end

    def edit
    end

    def create
      post = Post.find_by(id: comment_params[:post_id])
      return head :not_found unless post&.visible_to?(current_account)
      return head :forbidden unless post.allow_comments?

      @comment = post.comments.build(
        account: current_account,
        caption: comment_params[:caption],
      )

      if @comment.save
        redirect_to [:users, @comment], notice: t("flash.users.comments.created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      if @comment.update(comment_params.except(:post_id))
        redirect_to [:users, @comment], notice: t("flash.users.comments.updated")
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @comment.destroy!
      redirect_to users_comments_path, status: :see_other, notice: t("flash.users.comments.deleted")
    end

    private

    def set_comment
      @comment = current_account.comments.find_by(id: params[:id])
      head :not_found unless @comment
    end

    def comment_params
      params.require(:comment).permit(:caption, :post_id)
    end
  end
end
