require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CampaignDeletionTest < ActionDispatch::IntegrationTest
  include ShopTestHelper
  setup { prepare_shop }

  test "master deletes a populated campaign and preserves users and other campaigns" do
    buy_level("biology")
    @campaign.campaign_invitations.create!
    @campaign.create_camp!
    users_count = User.count
    other_campaign = Campaign.create!(name: "Preservada")
    sign_in_as(@master.user)
    get campaign_path(@campaign)
    assert_select ".campaign-delete-panel form[action=?]", campaign_path(@campaign)
    assert_difference "Campaign.count", -1 do
      delete campaign_path(@campaign), params: { confirmation_name: @campaign.name }
    end
    assert_redirected_to campaigns_path
    get campaign_updates_path(@campaign)
    assert_response :not_found
    assert_equal users_count, User.count
    assert Campaign.exists?(other_campaign.id)
    assert_not CharacterSheet.exists?(@sheet.id)
    assert_not CampaignMembership.exists?(@member.id)
    assert_not CharacterSheetHistoryEntry.where(character_sheet_id: @sheet.id).exists?
  end

  test "wrong name preserves the entire campaign" do
    sign_in_as(@master.user)
    assert_no_difference [ "Campaign.count", "CharacterSheet.count", "User.count" ] do
      delete campaign_path(@campaign), params: { confirmation_name: "wrong" }
    end
    assert_redirected_to campaign_path(@campaign)
    assert_match "nome exato", flash[:alert]
  end

  test "players and outsiders cannot delete a campaign" do
    sign_in_as(@member.user)
    get campaign_path(@campaign)
    assert_select ".campaign-delete-panel", count: 0
    delete campaign_path(@campaign), params: { confirmation_name: @campaign.name }
    assert_response :not_found
    assert Campaign.exists?(@campaign.id)
    unrelated = Campaign.create!(name: "Outra mesa")
    delete campaign_path(unrelated), params: { confirmation_name: unrelated.name }
    assert_response :not_found
    assert Campaign.exists?(unrelated.id)
  end
end
