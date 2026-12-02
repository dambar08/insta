# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Users::Bookmarks", type: :request do
  let(:user) { create(:user) }
  let(:post_record) { create(:post, account: user.account, caption: "A saved moment") }

  before { sign_in user }

  it "requires authentication to list bookmarks" do
    sign_out user

    get users_bookmarks_path

    expect(response).to have_http_status(:redirect)
  end

  it "saves a visible post and lists it in the account's bookmarks" do
    post users_bookmarks_path, params: { bookmark: { post_id: post_record.id } }

    expect(response).to redirect_to(users_bookmarks_path)

    get users_bookmarks_path

    expect(response.body).to include("A saved moment", "@#{user.account.username}")
  end

  it "offers save and remove controls on posts in the feed" do
    expect_feed_action("Save post to bookmarks")
    save_post
    expect_feed_action("Remove bookmark")
  end

  it "does not save a private post the account cannot view" do
    private_post = create(:post, account: create(:user).account)
    private_post.account.update!(private_account: true)

    post users_bookmarks_path, params: { bookmark: { post_id: private_post.id } }

    expect(response).to have_http_status(:not_found)
  end

  it "does not save a post from an account that has blocked the viewer" do
    owner = create(:user)
    blocked_post = create(:post, account: owner.account)
    AccountBlock.create!(blocker: owner.account, blocked: user.account)

    post users_bookmarks_path, params: { bookmark: { post_id: blocked_post.id } }

    expect(response).to have_http_status(:not_found)
  end

  it "is idempotent when a post is saved more than once" do
    save_post
    save_post

    get users_bookmarks_path

    expect(response.body.scan("A saved moment").size).to eq(1)
  end

  it "removes a bookmark owned by the signed-in account" do
    remove_bookmark(create_bookmark)
    expect_bookmark_not_listed
  end

  it "hides a saved post if it later becomes private and inaccessible" do
    save_post_that_later_becomes_private

    get users_bookmarks_path

    expect(response.body).not_to include("No longer visible")
  end

  it "ignores client-supplied bookmark ownership" do
    other_user = create(:user)
    save_as_other_account(other_user)
    expect_bookmark_owned_by_signed_in_account(other_user)
  end

  it "does not let another account remove a saved post" do
    bookmark = create_bookmark
    sign_out user
    sign_in create(:user)

    delete users_bookmark_path(bookmark)

    expect(response).to have_http_status(:not_found)
  end

  def expect_feed_action(label)
    post_record
    get users_app_root_path
    expect(response.body).to include(label)
  end

  def save_post
    post users_bookmarks_path, params: { bookmark: { post_id: post_record.id } }
  end

  def create_bookmark
    Bookmark.create!(accountable: user.account, bookmarkable: post_record)
  end

  def save_post_that_later_becomes_private
    other_user = create(:user)
    post = create(:post, account: other_user.account, caption: "No longer visible")
    Bookmark.create!(accountable: user.account, bookmarkable: post)
    other_user.account.update!(private_account: true)
  end

  def remove_bookmark(bookmark)
    delete users_bookmark_path(bookmark)
    expect(response).to redirect_to(users_bookmarks_path)
  end

  def expect_bookmark_not_listed
    get users_bookmarks_path
    expect(response.body).not_to include("A saved moment")
  end

  def save_as_other_account(other_user)
    post users_bookmarks_path, params: {
      bookmark: {
        post_id: post_record.id,
        accountable_id: other_user.account.id,
        accountable_type: "Account",
      },
    }
  end

  def expect_bookmark_owned_by_signed_in_account(other_user)
    get users_bookmarks_path
    expect(response.body).to include("A saved moment")
    sign_out user
    sign_in other_user
    get users_bookmarks_path
    expect(response.body).not_to include("A saved moment")
  end
end
