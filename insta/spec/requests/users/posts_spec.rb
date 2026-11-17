require 'rails_helper'

RSpec.describe "Users::Posts", type: :request do
  describe "post likes" do
    let(:user) { create(:user) }
    let(:post_record) { create(:post, account: user.account, caption: "Like this moment") }

    before { sign_in user }

    it "lets an account like and unlike a post from the feed" do
      like_post
      expect_liked_in_feed
      unlike_post
      expect_unliked_in_feed
    end

    def like_post
      post users_like_post_path(id: post_record.id)
    end

    def expect_liked_in_feed
      expect(response).to redirect_to(users_app_root_path)
      get users_app_root_path
      expect(response.body).to include("Unlike", "1 like")
    end

    def unlike_post
      delete users_unlike_post_path(id: post_record.id)
    end

    def expect_unliked_in_feed
      expect(response).to redirect_to(users_app_root_path)
      get users_app_root_path
      expect(response.body).to include("Like", "0 likes")
    end
  end
end
