# frozen_string_literal: true

module Users
  class BookmarksController < ApplicationController
    before_action :set_bookmark, only: :destroy

    def index
      @pagy, @bookmarks = pagy(
        current_account.bookmarks.includes(:bookmarkable).order(created_at: :desc),
      )
    end

    def create
      post = Post.find_by(id: bookmark_params[:post_id])
      return head :not_found unless post&.visible_to?(current_account)

      @bookmark = current_account.bookmarks.find_or_initialize_by(bookmarkable: post)
      return redirect_to users_bookmarks_path, notice: t("flash.users.bookmarks.created") if @bookmark.persisted?

      if @bookmark.save
        redirect_to users_bookmarks_path, notice: t("flash.users.bookmarks.created")
      else
        render plain: @bookmark.errors.full_messages.to_sentence, status: :unprocessable_entity
      end
    end

    def destroy
      @bookmark.destroy!
      redirect_to users_bookmarks_path, status: :see_other, notice: t("flash.users.bookmarks.deleted")
    end

    private

    def set_bookmark
      @bookmark = current_account.bookmarks.find_by(id: params[:id])
      head :not_found unless @bookmark
    end

    def bookmark_params
      params.require(:bookmark).permit(:post_id)
    end
  end
end
