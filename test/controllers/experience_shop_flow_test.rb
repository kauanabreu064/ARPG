require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class ExperienceShopFlowTest < ActionDispatch::IntegrationTest
  include ShopTestHelper
  setup do
    prepare_shop
    sign_in_as(@member.user)
  end

  test "XP indicator opens inline shop and purchase updates effective values" do
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "details#experience-shop summary", text: /100 XP/
    assert_difference("ShopPurchase.count", 1) { purchase_level }
    assert_redirected_to campaign_character_sheet_url(@campaign, shop: "open", anchor: "experience-shop")
    follow_redirect!
    assert_select "details#experience-shop[open]", count: 1
    assert_equal 3, @sheet.reload.aptitude_value("biology")
    assert_equal 94, @sheet.experience_points
  end

  test "approval request master decision and player confirmation are separate steps" do
    post campaign_shop_characteristic_requests_url(@campaign), params: { characteristic_request: { item_key: "cavaleiro" } }
    request = ShopCharacteristicRequest.last!
    assert request.pending?
    assert_equal 100, @sheet.reload.experience_points
    sign_in_as(@master.user)
    patch review_campaign_shop_characteristic_request_url(@campaign, request), params: { decision: "approve" }
    assert request.reload.approved?
    assert_equal [], @sheet.reload.campaign_characteristic_keys
    sign_in_as(@member.user)
    post campaign_shop_purchases_url(@campaign), params: { shop_purchase: {
      kind: "characteristic", item_key: "cavaleiro", characteristic_request_id: request.id,
      request_token: SecureRandom.uuid, expected_cost: 1, cost: 0, status: "refunded"
    } }
    assert_response :redirect
    assert_equal 99, @sheet.reload.experience_points
    assert_equal %w[cavaleiro], @sheet.campaign_characteristic_keys
    purchase = ShopPurchase.last!
    patch refund_campaign_shop_purchase_url(@campaign, purchase)
    assert_equal 100, @sheet.reload.experience_points
    assert_equal [], @sheet.campaign_characteristic_keys
  end

  test "player cannot approve own request or buy another player's authorization" do
    request = request_trait("cavaleiro")
    patch review_campaign_shop_characteristic_request_url(@campaign, request), params: { decision: "approve" }
    assert_response :not_found
    user = User.create!(email_address: "shop-other@example.com", password: "password")
    @campaign.campaign_memberships.create!(user: user, role: :player)
    sign_in_as(user)
    get campaign_shop_characteristic_request_url(@campaign, request)
    assert_response :not_found
    sign_in_as(@master.user)
    purchase_level
    assert_response :not_found
  end

  test "closed campaigns anonymous visitors and forged prices cannot purchase" do
    post campaign_shop_purchases_url(@campaign), params: { shop_purchase: {
      kind: "aptitude", item_key: "biology", expected_level: 0, request_token: SecureRandom.uuid, cost: 0
    } }
    assert_equal 100, @sheet.reload.experience_points
    @campaign.finished!
    get campaign_character_sheet_url(@campaign)
    assert_select "details#experience-shop", count: 0
    purchase_level
    assert_equal 100, @sheet.reload.experience_points
    sign_out
    purchase_level
    assert_redirected_to new_session_url
  end

  test "foreign purchase ids cannot refund XP" do
    purchase = buy_level("biology")
    sign_in_as(@master.user)
    patch refund_campaign_shop_purchase_url(@campaign, purchase)
    assert_response :not_found
    assert purchase.reload.active?
    assert_equal 94, @sheet.reload.experience_points
  end

  private

  def purchase_level
    post campaign_shop_purchases_url(@campaign), params: { shop_purchase: {
      kind: "aptitude", item_key: "biology", expected_level: 2, request_token: SecureRandom.uuid
    } }
  end
end
