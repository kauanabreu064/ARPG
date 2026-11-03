require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CampaignCharacterSheetsControllerTest < ActionDispatch::IntegrationTest
  include ShopTestHelper
  setup { prepare_shop }

  test "master sees completed current sheet without player editing controls" do
    sign_in_as(@master.user)
    get campaign_player_character_sheet_url(@campaign, membership_id: @member.id)
    assert_response :success
    assert_select ".sheet-profile h1", text: "Lia"
    assert_select ".character-dashboard #resources", count: 1
    assert_select "form:not([data-aptitude-adjustment]), [data-resource-picker], [data-resource-position], [data-inventory-add-open]", count: 0
    assert_select "[data-aptitude-picker]", count: 18
    get campaign_url(@campaign)
    assert_select ".workspace-member a[href=?]", campaign_player_character_sheet_path(@campaign, membership_id: @member.id), count: 1
    assert_select ".master-character-list", count: 0
    assert_select ".workspace-member .master-player-resources", count: 1
    assert_select ".master-session-tools:not([open])", count: 1
    assert_select ".master-player-actions a", count: 3
  end

  test "decision badges show pending approvals only and remain scoped to campaign" do
    request = request_trait("cavaleiro")
    ShopCharacteristicRequest.create!(character_sheet: character_sheets(:two), requested_by: users(:two), item_key: "cavaleiro")
    sign_in_as(@master.user)
    get campaign_url(@campaign)
    assert_select ".master-decision-badge", text: "1", count: 1
    assert_select "a[aria-label='Características: 1 pedido pendente']", count: 1
    request.review_by(actor: @master.user, decision: "reject")
    get campaign_url(@campaign)
    assert_select ".master-decision-badge", count: 0
  end

  test "draft sheets and foreign campaign members are not visible" do
    sign_in_as(@master.user)
    @sheet.update_columns(creation_completed: false)
    get campaign_player_character_sheet_url(@campaign, membership_id: @member.id)
    assert_response :not_found
    get campaign_url(@campaign)
    assert_select ".master-view-sheet", count: 0
    get campaign_player_character_sheet_url(@campaign, membership_id: campaign_memberships(:two).id)
    assert_response :not_found
  end

  test "player and master outside campaign cannot use master sheet consultation" do
    sign_in_as(@member.user)
    get campaign_player_character_sheet_url(@campaign, membership_id: @member.id)
    assert_response :not_found
    sign_in_as(@master.user)
    get campaign_player_character_sheet_url(campaigns(:two), membership_id: @member.id)
    assert_response :not_found
  end
end
