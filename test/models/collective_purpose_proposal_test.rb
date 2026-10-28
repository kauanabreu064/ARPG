require "test_helper"

class CollectivePurposeProposalTest < ActiveSupport::TestCase
  setup do
    @proposal = CollectivePurposeProposal.new(
      campaign_membership: campaign_memberships(:one),
      description: "Reconstruir um abrigo para a comunidade"
    )
  end

  test "persists a proposal with a description and campaign membership" do
    assert @proposal.save
    assert_equal campaign_memberships(:one), @proposal.reload.campaign_membership
    assert_equal "Reconstruir um abrigo para a comunidade", @proposal.description
  end

  test "rejects a blank description" do
    [ nil, "", "   " ].each do |description|
      @proposal.description = description

      assert_not @proposal.save
      assert @proposal.errors.of_kind?(:description, :blank)
    end
  end

  test "requires a campaign membership" do
    @proposal.campaign_membership = nil

    assert_not @proposal.save
    assert @proposal.errors.of_kind?(:campaign_membership, :blank)
  end
end
