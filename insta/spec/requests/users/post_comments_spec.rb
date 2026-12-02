# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Users::PostComments", type: :request do
  let(:user) { create(:user) }
  let(:post_record) { create(:post, account: user.account, caption: "A photo") }

  before { sign_in user }

  it "requires authentication for the legacy comments index" do
    sign_out user

    get users_comments_path

    expect(response).to have_http_status(:redirect)
  end

  it "only lists comments authored by the signed-in account on the legacy page" do
    create_own_and_other_accounts_comments

    get users_comments_path

    expect(response.body).to include("My comment")
    expect(response.body).not_to include("Another user's comment")
  end

  it "does not allow the legacy controller to edit another account's comment" do
    other_user = create(:user)
    other_post = create(:post, account: other_user.account)
    comment = create(:comment, commentable: other_post, account: other_user.account, caption: "Private to its author")

    get edit_users_comment_path(comment)

    expect(response).to have_http_status(:not_found)
  end

  it "rejects legacy comments on posts where comments are disabled" do
    post_record.update!(allow_comment: false)

    post users_comments_path, params: { comment: { post_id: post_record.id, caption: "Not allowed" } }

    expect(response).to have_http_status(:forbidden)
  end

  it "rejects legacy comments on private posts the viewer cannot see" do
    private_post = create(:post, account: create(:user).account)
    private_post.account.update!(private_account: true)

    post users_comments_path, params: { comment: { post_id: private_post.id, caption: "Private" } }

    expect(response).to have_http_status(:not_found)
  end

  it "creates and renders a comment and a reply in the feed" do
    create_comment
    expect_comment_in_feed
    create_reply
    expect_reply_in_feed
  end

  it "does not let another account delete your comment" do
    expect_another_account_cannot_delete_comment
    expect_comment_remains_in_feed
  end

  def create_own_and_other_accounts_comments
    create(:comment, commentable: post_record, account: user.account, caption: "My comment")
    other_user = create(:user)
    other_post = create(:post, account: other_user.account)
    create(:comment, commentable: other_post, account: other_user.account, caption: "Another user's comment")
  end

  def expect_another_account_cannot_delete_comment
    create_comment
    get users_app_root_path
    comment_id = response.body.match(%r{action="/app/comments/(\d+)"})[1]
    other_user = create(:user)
    sign_out user
    sign_in other_user
    delete users_post_comment_path(id: comment_id)
    expect(response).to have_http_status(:not_found)
    sign_out other_user
    sign_in user
  end

  def expect_comment_remains_in_feed
    get users_app_root_path
    expect(response.body).to include("Beautiful photo")
  end

  it "rejects comments on a post when its owner has disabled comments" do
    post_record.update!(allow_comment: false)

    post users_post_comments_path(post_id: post_record.id), params: { comment: { caption: "Not allowed" } }

    expect(response).to have_http_status(:forbidden)
  end

  it "does not allow comments on a private post the viewer cannot see" do
    private_post = create(:post, account: create(:user).account)
    private_post.account.update!(private_account: true)

    post users_post_comments_path(post_id: private_post.id), params: { comment: { caption: "Private" } }

    expect(response).to have_http_status(:not_found)
  end

  def create_comment
    post users_post_comments_path(post_id: post_record.id), params: { comment: { caption: "Beautiful photo" } }
    expect(response).to redirect_to(users_app_root_path)
  end

  def expect_comment_in_feed
    get users_app_root_path
    expect(response.body).to include("Beautiful photo")
  end

  def create_reply
    parent_comment_id = response.body.match(%r{/app/posts/#{post_record.id}/comments/(\d+)/replies})[1]
    post users_post_comment_replies_path(post_id: post_record.id, comment_id: parent_comment_id),
      params: { comment: { caption: "Thank you!" } }
    expect(response).to redirect_to(users_app_root_path)
  end

  def expect_reply_in_feed
    get users_app_root_path
    expect(response.body).to include("Beautiful photo", "Thank you!")
  end
end
