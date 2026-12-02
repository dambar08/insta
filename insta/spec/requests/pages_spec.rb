require 'rails_helper'

RSpec.describe "Pages", type: :request do
  describe "GET /" do
    it "renders the landing page with links to public information" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Join today.")
      expect(response.body).to include(about_pages_path, tos_pages_path, privacy_pages_path, cookies_pages_path, accessibility_pages_path)
    end
  end

  describe "public information pages" do
    it "renders the about page" do
      get about_pages_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("We built insta for the moments in between.")
    end

    it "renders the terms of service" do
      get tos_pages_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("The rules for using insta, in plain language.")
    end

    it "renders the cookie policy" do
      get cookies_pages_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Cookies used by insta", "Essential", "Optional")
    end

    it "renders the privacy policy without not-found content" do
      get privacy_pages_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("What insta collects, why we collect it, and the choices you have.")
      expect(response.body).not_to include("Nothing to see here")
    end

    it "renders the accessibility statement" do
      get accessibility_pages_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Accessibility", "WCAG 2.2 level AA")
    end
  end
end
