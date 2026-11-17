module Users
  class ExploresController < ApplicationController
    def show
      @pagy, @posts = pagy(Post.from_available_accounts.includes(assets: { attachment_attachment: :blob }).order(created_at: :desc))
    end

    def trending
      @pagy, @posts = pagy(Post.from_available_accounts)
    end
  end
end
