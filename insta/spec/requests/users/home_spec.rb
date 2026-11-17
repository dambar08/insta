# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Users::Home", type: :request do
  let(:account) { create(:user).account }

  before do
    sign_in account.user
  end

  describe "GET /app" do
    it "renders the feed and a next-page link when more posts are available" do
      create_feed_posts
      get users_app_root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Your corner of insta", "Feed post 1", "Feed post 5", "posts_page_2", 'loading="lazy"', "Load more posts")
      expect(response.body).not_to include("Feed post 6", ">Show</div>")
    end

    it "loads the next frame and omits the next page when the feed ends" do
      create_feed_posts
      get users_app_root_path(page: 2), headers: { "Turbo-Frame" => "posts_page_2" }

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/html")
      expect_final_feed_page
    end

    it "shows a useful empty state when there are no posts" do
      get users_app_root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Your feed starts here", "Explore people and posts")
    end

    it "shows posts only from followed accounts and the signed-in account" do
      create_visible_feed_posts
      get users_app_root_path
      expect_visible_feed_posts
    end

    it "links feed authors to their public profiles" do
      author = create(:user).account
      account.follow(author)
      create(:post, account: author, caption: "Profile link post")

      get users_app_root_path

      expect(response.body).to include(%(href="/@#{author.username}"))
    end

    it "excludes blocked and muted accounts from the feed" do
      create_blocked_and_muted_feed_posts
      get users_app_root_path
      expect_blocked_and_muted_posts_hidden
    end

    it "excludes accounts pending deletion from the feed" do
      expect_pending_deletion_post_hidden(create(:user))
    end

    def create_feed_posts
      6.times do |index|
        create(:post, account: account, caption: "Feed post #{index + 1}", created_at: (index + 1).minutes.ago)
      end
    end

    def create_visible_feed_posts
      followed = create(:user).account
      account.follow(followed)
      create(:post, account: account, caption: "My post")
      create(:post, account: followed, caption: "Followed post")
      create(:post, account: create(:user).account, caption: "Unfollowed post")
    end

    def expect_visible_feed_posts
      expect(response.body).to include("My post", "Followed post")
      expect(response.body).not_to include("Unfollowed post")
    end

    def create_blocked_and_muted_feed_posts
      blocked = create(:user).account
      muted = create(:user).account
      account.follow(blocked)
      account.follow(muted)
      AccountBlock.create!(blocker: account, blocked: blocked)
      AccountMute.create!(muter: account, muted: muted)
      create(:post, account: blocked, caption: "Blocked post")
      create(:post, account: muted, caption: "Muted post")
    end

    def expect_blocked_and_muted_posts_hidden
      expect(response.body).not_to include("Blocked post", "Muted post")
    end

    def expect_pending_deletion_post_hidden(author)
      account.follow(author.account)
      create(:post, account: author.account, caption: "Pending deletion post")
      author.update!(deleted_at: Time.current)

      get users_app_root_path

      expect(response.body).not_to include("Pending deletion post")
    end

    def expect_final_feed_page
      expect(response.body).to include('id="posts_page_2"', "Feed post 6")
      expect(response.body).not_to include("posts_page_3", "Load more posts")
    end
  end
end
