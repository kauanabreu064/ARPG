require "test_helper"
require_relative "../test_helpers/equipment_proposal_test_helper"

class EquipmentProposalsControllerTest < ActionDispatch::IntegrationTest
  include EquipmentProposalTestHelper
  setup do
    prepare_shop
    sign_in_as(@member.user)
  end

  test "player proposes master reviews and approved equipment appears in campaign inventory catalog" do
    get new_campaign_equipment_proposal_url(@campaign)
    assert_response :success
    attributes = proposal_attributes.merge(status: "approved", requested_by_id: @master.user_id, reviewed_by_id: @member.user_id)
    post campaign_equipment_proposals_url(@campaign), params: { equipment_proposal: attributes }
    proposal = EquipmentProposal.last!
    assert proposal.pending?
    assert_equal @member.user, proposal.requested_by
    assert_nil proposal.reviewed_by
    sign_in_as(@master.user)
    get campaign_equipment_proposal_url(@campaign, proposal)
    assert_response :success
    patch review_campaign_equipment_proposal_url(@campaign, proposal), params: { decision: "approve", review_comment: "Aprovado." }
    assert proposal.reload.approved?
    assert_equal proposal.id, @sheet.reload.current_inventory.last["proposal_id"]
    sign_in_as(@member.user)
    get campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { q: "LANCA", kind: "artifact" }
    assert_redirected_to campaign_character_sheet_url(@campaign, anchor: "inventory-state")
    follow_redirect!
    assert_select "input[type=radio][name='inventory[catalog_key]'][value='custom:#{proposal.id}']"
    get new_campaign_equipment_proposal_url(@campaign), params: { revision_of_id: proposal.id }
    assert_response :success
    assert_select "input[name='equipment_proposal[name]'][value='Lança de sucata']"
  end

  test "pending proposals are private and players cannot approve or forge foreign catalog entries" do
    proposal = propose
    patch review_campaign_equipment_proposal_url(@campaign, proposal), params: { decision: "approve" }
    assert_response :not_found
    user = User.create!(email_address: "proposal-other@example.com", password: "password")
    member = @campaign.campaign_memberships.create!(user: user, role: :player)
    sign_in_as(user)
    get campaign_equipment_proposal_url(@campaign, proposal)
    assert_response :not_found
    sign_in_as(@master.user)
    patch review_campaign_equipment_proposal_url(@campaign, proposal), params: { decision: "approve" }
    sign_in_as(user)
    get campaign_equipment_proposal_url(@campaign, proposal)
    assert_response :success
    assert_not_equal @member.id, member.id
    sign_in_as(@member.user)
    other_campaign = Campaign.create!(name: "Outra campanha", status: :in_progress)
    other_campaign.campaign_memberships.create!(user: @member.user, role: :master)
    get campaign_equipment_proposal_url(other_campaign, proposal)
    assert_response :not_found
    patch review_campaign_equipment_proposal_url(other_campaign, proposal), params: { decision: "approve" }
    assert_response :not_found
    assert_not InventoryCatalog.entries(campaign: other_campaign).key?("custom:#{proposal.id}")
    assert_raises(ManageCharacterInventory::Error) do
      ManageCharacterInventory.call(sheet: @sheet.reload, actor: @member.user, action: "add", attributes: {
        revision: @sheet.inventory_revision, catalog_key: "custom:#{proposal.id + 9999}", quantity: "1"
      })
    end
  end

  test "invalid proposals render errors and finished campaigns block decisions and submission" do
    post campaign_equipment_proposals_url(@campaign), params: { equipment_proposal: proposal_attributes.merge(effects: "") }
    assert_response :unprocessable_entity
    assert_select "main form", count: 1
    proposal = propose
    @campaign.finished!
    sign_in_as(@master.user)
    patch review_campaign_equipment_proposal_url(@campaign, proposal), params: { decision: "approve" }
    assert_response :redirect
    assert proposal.reload.pending?
    sign_in_as(@member.user)
    assert_no_difference("EquipmentProposal.count") do
      post campaign_equipment_proposals_url(@campaign), params: { equipment_proposal: proposal_attributes }
    end
    assert_response :unprocessable_entity
    get campaign_equipment_proposal_url(@campaign, proposal)
    assert_response :success
    assert_select "main form", count: 0
  end
end
