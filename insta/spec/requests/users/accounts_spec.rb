require 'rails_helper'

RSpec.describe "Users::Accounts", type: :request do
  describe "GET /app/account/export" do
    it "downloads only the signed-in account's data as JSON" do
      expect_account_export_for(create(:user))
    end

    it "requires a signed-in user" do
      get "/app/account/export"

      expect(response).to have_http_status(:redirect)
    end
  end

  describe "account deletion" do
    it "hides the account and schedules deletion after the grace period" do
      expect_deletion_request_hides_account(create(:user))
    end

    it "requires the current password to request deletion" do
      user = create(:user)
      sign_in user

      delete request_deletion_users_account_path, params: { current_password: "incorrect" }

      expect(response).to redirect_to(users_settings_path)
      expect(user.reload.deleted_at).to be_nil
    end

    it "allows the signed-in user to cancel deletion" do
      user = create(:user, deleted_at: Time.current)
      sign_in user

      patch cancel_deletion_users_account_path

      expect(response).to redirect_to(users_app_root_path)
      expect(user.reload.deleted_at).to be_nil
    end

    it "does not allow cancellation after the grace period" do
      user = create(:user, deleted_at: 31.days.ago)
      sign_in user

      patch cancel_deletion_users_account_path

      expect(response).to redirect_to(deletion_pending_users_account_path)
      expect(user.reload.deleted_at).to be_present
    end

    it "uses the grace-period flow for the Devise account deletion route" do
      user = create(:user)
      sign_in user

      delete registration_path(:user), params: { user: { current_password: "password123" } }

      expect(response).to redirect_to(deletion_pending_users_account_path)
      expect(user.reload.deleted_at).to be_present
    end
  end

  def expect_account_export_for(user)
    other_user = create(:user)
    create(:post, account: user.account, caption: "My export post")
    create(:post, account: other_user.account, caption: "Another account's post")
    sign_in user
    get "/app/account/export"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")
    expect(response.headers["Content-Disposition"]).to include("attachment")
    expect(response.body).to include(user.email, "My export post")
    expect(response.body).not_to include("Another account's post")
  end

  def expect_deletion_request_hides_account(user)
    sign_in user
    expect do
      delete request_deletion_users_account_path, params: { current_password: "password123" }
    end.to have_enqueued_job(Users::PurgeDeletedAccountJob)
    expect(response).to redirect_to(deletion_pending_users_account_path)
    expect(user.reload.deleted_at).to be_present
    get deletion_pending_users_account_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("scheduled for deletion", "Cancel deletion and restore my account")
    get users_app_root_path
    expect(response).to redirect_to(deletion_pending_users_account_path)
    get "/@#{user.account.username}"
    expect(response).to have_http_status(:not_found)
  end
end
