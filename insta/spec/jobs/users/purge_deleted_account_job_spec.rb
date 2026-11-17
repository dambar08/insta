# frozen_string_literal: true

require "rails_helper"

RSpec.describe Users::PurgeDeletedAccountJob, type: :job do
  it "permanently deletes an account after the 30-day grace period" do
    expect_permanent_deletion(create(:user, deleted_at: 31.days.ago))
  end

  it "does not delete an account before the grace period expires" do
    user = create(:user, deleted_at: 29.days.ago)

    described_class.perform_now(user.id, user.deleted_at.iso8601(6))

    expect(User.exists?(user.id)).to be(true)
  end

  it "does not purge an account after its deletion request was canceled" do
    user = create(:user, deleted_at: 20.days.ago)
    requested_at = user.deleted_at.iso8601(6)
    user.update!(deleted_at: nil)

    described_class.perform_now(user.id, requested_at)

    expect(User.exists?(user.id)).to be(true)
  end

  def expect_permanent_deletion(user)
    post = create(:post, account: user.account)
    comment = create(:comment, account: user.account, commentable: post, caption: "My comment")
    reply = create(:comment, account: create(:user).account, commentable: post, caption: "A reply")
    requested_at = user.deleted_at.iso8601(6)

    described_class.perform_now(user.id, requested_at)

    expect(User.exists?(user.id)).to be(false)
    expect(Comment.with_deleted.exists?(comment.id)).to be(false)
    expect(Comment.with_deleted.exists?(reply.id)).to be(false)
  end
end
