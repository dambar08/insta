# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Users::PostManagement", type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  it "renders the post creation form" do
    get new_users_post_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Photos or videos", "Share post")
  end

  it "shows the share action when the feed is empty" do
    get users_app_root_path

    expect(response.body).to include("Share a post")
  end

  it "shows management controls for posts in the signed-in account's feed" do
    create(:post, account: user.account, caption: "My managed post")

    get users_app_root_path

    expect(response.body).to include("Edit post", "Delete post")
  end

  it "creates a post under the signed-in account" do
    post "/app/posts", params: { post: { caption: "My first moment" } }

    expect(response).to redirect_to(users_app_root_path)

    get users_app_root_path

    expect(response.body).to include("My first moment")
  end

  it "does not expose the unscoped legacy posts listing" do
    get "/posts"

    expect(response).to have_http_status(:not_found)
  end

  it "ignores a client-supplied owner when creating a post" do
    other_user = create(:user)
    create_post_as_other_account(other_user)
    expect_post_belongs_to_signed_in_account(other_user)
  end

  it "does not let an account edit another account's post" do
    other_post = create(:post, account: create(:user).account, caption: "Original caption")

    patch users_post_path(other_post), params: { post: { caption: "Changed caption" } }

    expect(response).to have_http_status(:not_found)
  end

  it "does not let an account delete another account's post" do
    other_post = create(:post, account: create(:user).account)

    delete users_post_path(other_post)

    expect(response).to have_http_status(:not_found)
  end

  it "updates a post owned by the signed-in account" do
    post_record = create(:post, account: user.account, caption: "Original caption")

    patch users_post_path(post_record), params: { post: { caption: "Updated caption" } }

    expect(response).to redirect_to(users_app_root_path)
    expect_post_caption("Updated caption", "Original caption")
  end

  it "deletes a post owned by the signed-in account" do
    post_record = create(:post, account: user.account, caption: "Delete this moment")

    delete users_post_path(post_record)

    expect(response).to have_http_status(:see_other)
    get users_app_root_path
    expect(response.body).not_to include("Delete this moment")
  end

  it "attaches supported video media to a post" do
    upload = video_upload("moment.mp4")
    post "/app/posts", params: { post: { caption: "A video moment", attachments: [upload] } }

    expect(response).to redirect_to(users_app_root_path)
    get users_app_root_path

    expect(response.body).to include("<video")
  end

  it "rejects unsupported media content types" do
    upload = media_upload("notes.txt", "text/plain", "not media")
    post "/app/posts", params: { post: { caption: "Not a media post", attachments: [upload] } }

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "rejects a media file larger than 25 MB" do
    upload = video_upload("oversized.mp4", "x" * (25.megabytes + 1))
    post "/app/posts", params: { post: { caption: "Too large", attachments: [upload] } }

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "rejects more than 10 media files" do
    uploads = Array.new(11) { |index| video_upload("clip-#{index}.mp4") }

    post "/app/posts", params: { post: { caption: "Too many files", attachments: uploads } }

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "allows and renders up to 10 media files" do
    uploads = Array.new(10) { |index| video_upload("clip-#{index}.mp4") }
    post "/app/posts", params: { post: { caption: "A carousel", attachments: uploads } }
    expect(response).to redirect_to(users_app_root_path)
    get users_app_root_path

    expect(response.body.scan("<video").size).to eq(10)
  end

  it "accepts a media file exactly 25 MB in size" do
    upload = video_upload("boundary.mp4", "x" * 25.megabytes)
    post "/app/posts", params: { post: { caption: "At the limit", attachments: [upload] } }

    expect(response).to redirect_to(users_app_root_path)
  end

  def video_upload(filename, data = "video data")
    media_upload(filename, "video/mp4", data)
  end

  def media_upload(filename, content_type, data)
    Rack::Test::UploadedFile.new(
      StringIO.new(data),
      content_type,
      original_filename: filename,
    )
  end

  def expect_post_caption(present_caption, absent_caption)
    get users_app_root_path
    expect(response.body).to include(present_caption)
    expect(response.body).not_to include(absent_caption)
  end

  def create_post_as_other_account(other_user)
    post "/app/posts", params: { post: { caption: "Owned by me", account_id: other_user.account.id } }
  end

  def expect_post_belongs_to_signed_in_account(other_user)
    get users_app_root_path
    expect(response.body).to include("Owned by me")
    sign_out user
    sign_in other_user
    get users_app_root_path
    expect(response.body).not_to include("Owned by me")
  end
end
