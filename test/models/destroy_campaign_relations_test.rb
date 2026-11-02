require "test_helper"
require_relative "../test_helpers/purpose_cycle_test_helper"
require_relative "../test_helpers/equipment_proposal_test_helper"

class DestroyCampaignRelationsTest < ActiveSupport::TestCase
  include PurposeCycleTestHelper
  include EquipmentProposalTestHelper
  setup { prepare_purpose_cycle }

  test "deletion handles mutual purpose choices restoration cycles and equipment revisions" do
    fulfill_and_start
    propose_all
    choose_for(@member, @other)
    choose_for(@other, @member)
    buy_level("biology")
    entry = @sheet.history_entries.last!
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, entry: entry, actor: @member.user)
    entry.update!(restoration_request: request)
    proposal = propose
    proposal.review_by(actor: @master.user, decision: "approve")
    EquipmentProposal.submit(sheet: @sheet.reload, actor: @member.user,
      attributes: proposal_attributes, revision_of: proposal)
    ids = @campaign.character_sheets.pluck(:id)
    users = @campaign.users.pluck(:id)
    DestroyCampaign.call(campaign: @campaign, actor: @master.user, confirmation: @campaign.name)
    assert_not Campaign.exists?(@campaign.id)
    assert_not CharacterSheet.where(id: ids).exists?
    assert_not CharacterSheetRestorationRequest.where(character_sheet_id: ids).exists?
    assert_not EquipmentProposal.where(character_sheet_id: ids).exists?
    assert_not PurposeCycle.exists?(@cycle.id)
    assert_equal users.size, User.where(id: users).count
  end
end
