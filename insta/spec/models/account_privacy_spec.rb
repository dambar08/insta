# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Account privacy relationships", type: :model do
  it "defaults teen accounts to private while leaving adults public" do
    teen = create(:user, dob: 16.years.ago.to_date).account
    adult = create(:user, dob: 20.years.ago.to_date).account

    expect(teen).to be_private_account
    expect(adult).not_to be_private_account
  end

  it "does not allow an account to mute itself" do
    account = create(:user).account
    mute = AccountMute.new(muter: account, muted: account)

    expect(mute).not_to be_valid
  end

  it "does not allow an account to add itself to Close Friends" do
    account = create(:user).account
    membership = CloseFriendMembership.new(account: account, close_friend: account)

    expect(membership).not_to be_valid
  end

  it "does not allow an account to request to follow itself" do
    account = create(:user).account
    request = FollowRequest.new(account: account, target_account: account)

    expect(request).not_to be_valid
  end
end
