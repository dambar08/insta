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
  end
end
