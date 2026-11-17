# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Users::Relationships", type: :request do
  let(:user) { create(:user) }
  let(:account) { user.account }

  before { sign_in user }

  it "follows public accounts immediately" do
    target = create(:user).account

    post users_follow_account_path(username: target.username)

    expect(account.reload).to be_following(target)
    expect(FollowRequest.exists?(account: account, target_account: target)).to be(false)
  end

  it "creates a follow request for private accounts" do
    target = create(:user).account
    target.update!(private_account: true)

    post users_follow_account_path(username: target.username)

    expect(FollowRequest.exists?(account: account, target_account: target)).to be(true)
    expect(account.reload).not_to be_following(target)
  end

  it "accepts a follow request only for its target account" do
    requester = create(:user).account
    request = FollowRequest.create!(account: requester, target_account: account)

    patch users_accept_follow_request_path(id: request.id)

    expect(account.reload).to be_following(requester)
    expect(FollowRequest.exists?(id: request.id)).to be(false)
  end

  it "lists only requests sent to the signed-in account" do
    requester, unrelated_target = create_follow_request_inbox
    get users_follow_requests_path
    expect_follow_request_inbox(requester, unrelated_target)
  end

  it "rejects a follow request without creating a follow" do
    requester = create(:user).account
    request = FollowRequest.create!(account: requester, target_account: account)

    delete users_reject_follow_request_path(id: request.id)

    expect(FollowRequest.exists?(id: request.id)).to be(false)
    expect(account.reload).not_to be_following(requester)
  end

  it "blocks an account and removes both follow directions" do
    target = create(:user).account
    create_mutual_follows(target)
    post users_block_account_path(username: target.username)
    expect_blocked_and_unfollowed(target)
  end

  it "adds and removes a Close Friend" do
    target = create(:user).account

    post users_add_close_friend_path(username: target.username)
    expect(account.close_friends).to include(target)

    delete users_remove_close_friend_path(username: target.username)
    expect(account.close_friends).not_to include(target)
  end

  it "requires authentication" do
    sign_out user

    post users_follow_account_path(username: create(:user).account.username)

    expect(response).to have_http_status(:redirect)
  end

  def create_mutual_follows(target)
    account.follow(target)
    target.follow(account)
  end

  def expect_blocked_and_unfollowed(target)
    expect(AccountBlock.exists?(blocker: account, blocked: target)).to be(true)
    expect(account.reload).not_to be_following(target)
    expect(target.reload).not_to be_following(account)
  end

  def create_follow_request_inbox
    requester = create(:user).account
    unrelated_target = create(:user).account
    FollowRequest.create!(account: requester, target_account: account)
    FollowRequest.create!(account: create(:user).account, target_account: unrelated_target)
    [requester, unrelated_target]
  end

  def expect_follow_request_inbox(requester, unrelated_target)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("@#{requester.username}")
    expect(response.body).not_to include("@#{unrelated_target.username}")
  end
end
