require 'rails_helper'

RSpec.describe "Users::Settings", type: :request do
  describe "GET /app/settings" do
    it "shows the signed-in user's account details and settings links" do
      user = create(:user)
      sign_in user

      get users_settings_path

      expect(response).to have_http_status(:ok)
      expect_settings_page(user)
    end

    it "requires a signed-in user" do
      get users_settings_path

      expect(response).to have_http_status(:redirect)
    end

    describe "PATCH /app/settings" do
      it "updates profile details and account privacy" do
        user = create(:user)
        sign_in user

        update_profile
        expect_saved_profile(user)
      end
    end

    def update_profile
      patch users_update_settings_path, params: {
        account: {
          firstname: "Alex",
          bio: "A few moments from my day",
          website_url: "https://example.test",
          private_account: "1",
        },
      }
      expect(response).to redirect_to(users_settings_path)
    end

    def expect_saved_profile(user)
      expect(user.account.reload).to have_attributes(
        firstname: "Alex",
        bio: "A few moments from my day",
        website_url: "https://example.test",
        private_account: true,
      )
    end
  end

  def expect_settings_page(user)
    expect(response.body).to include(
      "Settings",
      "@#{user.account.username}",
      user.email,
      "Download your data",
      export_users_account_path(format: :json),
      "Delete account",
      request_deletion_users_account_path,
      edit_user_registration_path,
      privacy_pages_path,
      cookies_pages_path,
    )
  end
end
