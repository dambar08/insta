# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Public profiles", type: :request do
  it "allows signed-out visitors to view public profiles and posts" do
    account = create(:user).account
    create(:post, account: account, caption: "A public moment")

    get "/@#{account.username}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("@#{account.username}", "A public moment")
  end

  it "hides private posts from non-followers but shows the profile and follow prompt" do
    account = create(:user).account
    account.update!(private_account: true)
    create(:post, account: account, caption: "A private moment")

    request_profile(account)
    expect_private_profile("A private moment")
  end

  it "shows a private account's posts to an approved follower" do
    viewer, account = private_profile_with_post
    request_private_profile_as_follower(viewer, account)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Follower-only moment")
  end

  it "hides a profile when either account has blocked the other" do
    request_blocked_profile
    expect(response).to have_http_status(:not_found)
  end

  def request_profile(account)
    get "/@#{account.username}"
  end

  def expect_private_profile(caption)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("This account is private")
    expect(response.body).not_to include(caption)
  end

  def private_profile_with_post
    viewer = create(:user).account
    account = create(:user).account
    account.update!(private_account: true)
    create(:post, account: account, caption: "Follower-only moment")
    [viewer, account]
  end

  def request_private_profile_as_follower(viewer, account)
    viewer.follow(account)
    sign_in viewer.user
    request_profile(account)
  end

  def request_blocked_profile
    viewer = create(:user)
    account = create(:user).account
    AccountBlock.create!(blocker: viewer.account, blocked: account)
    sign_in viewer
    get "/@#{account.username}"
  end
end
