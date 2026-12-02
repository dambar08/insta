# == Schema Information
#
# Table name: follow_requests
#
#  id                :bigint           not null, primary key
#  notify            :boolean          default(FALSE), not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  account_id        :bigint
#  target_account_id :bigint
#
# Indexes
#
#  index_follow_requests_on_account_id                        (account_id)
#  index_follow_requests_on_account_id_and_target_account_id  (account_id,target_account_id) UNIQUE
#  index_follow_requests_on_target_account_id                 (target_account_id)
#
# Foreign Keys
#
#  fk_rails_...  (target_account_id => accounts.id)
#
require 'rails_helper'

RSpec.describe FollowRequest, type: :model do
  describe ".limit_for_account" do
    before do
      stub_const("FollowRequest::LIMIT", 7_500)
      stub_const("FollowRequest::RATIO", 1.1)
    end

    it "uses the global limit while the account is below it" do
      account = Struct.new(:following_count, :followers_count).new(7_499, 100)

      expect(described_class.limit_for_account(account)).to eq(7_500)
    end

    it "scales the limit by follower count after reaching the global limit" do
      account = Struct.new(:following_count, :followers_count).new(7_500, 10_000)

      expect(described_class.limit_for_account(account)).to eq(11_000)
    end

    it "never lowers the limit below the global threshold" do
      account = Struct.new(:following_count, :followers_count).new(7_500, 1_000)

      expect(described_class.limit_for_account(account)).to eq(7_500)
    end
  end
end
