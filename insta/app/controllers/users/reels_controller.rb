module Users
  class ReelsController < ApplicationController
    def index
      post = Post.from_available_accounts.sample
      if post.present?
        redirect_to users_reel_path(post)
      end
    end

    def show
    end
  end
end
