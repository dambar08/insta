# frozen_string_literal: true

require "rails_helper"

RSpec.describe Users::BookmarksController, type: :routing do
  it "routes bookmark listing, creation, and removal" do
    expect(get: "/app/bookmarks").to route_to("users/bookmarks#index")
    expect(post: "/app/bookmarks").to route_to("users/bookmarks#create")
    expect(delete: "/app/bookmarks/1").to route_to("users/bookmarks#destroy", id: "1")
  end

  it "does not expose bookmark editing routes" do
    expect(get: "/app/bookmarks/new").not_to be_routable
    expect(get: "/app/bookmarks/1/edit").not_to be_routable
    expect(patch: "/app/bookmarks/1").not_to be_routable
  end
end
