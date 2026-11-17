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
end
