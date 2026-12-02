require 'rails_helper'

RSpec.describe VerificationRequestPolicy, type: :policy do
  subject(:policy) { described_class.new(user, VerificationRequest.new) }

  let(:user) { User.new }

  it "denies actions by default" do
    expect(policy.index?).to be(false)
    expect(policy.show?).to be(false)
    expect(policy.create?).to be(false)
    expect(policy.new?).to be(false)
    expect(policy.update?).to be(false)
    expect(policy.edit?).to be(false)
    expect(policy.destroy?).to be(false)
  end

  it "requires an explicit scope implementation" do
    scope = described_class::Scope.new(user, VerificationRequest.all)

    expect { scope.resolve }.to raise_error(NotImplementedError)
  end
end
