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

  test "request stays in sheet and master approval automatically buys characteristic" do
    post campaign_shop_characteristic_requests_url(@campaign), params: { characteristic_request: { item_key: "cavaleiro" } }
    request = ShopCharacteristicRequest.last!
    assert request.pending?
    assert_redirected_to campaign_character_sheet_url(@campaign, shop: "open", anchor: "experience-shop")
    get campaign_character_sheet_url(@campaign, shop: "open")
    assert_select "a[href='#{campaign_shop_characteristic_requests_path(@campaign)}']", count: 0
    assert_select "a[href='#{campaign_shop_characteristic_request_path(@campaign, request)}']", count: 0
    assert_select '[data-shop-card="characteristic-cavaleiro"]', count: 1 do
      assert_select ".xp-request-state", text: /Em análise pelo mestre/
      assert_select "form", count: 0
    end
    assert_equal 100, @sheet.reload.experience_points
    sign_in_as(@master.user)
    patch review_campaign_shop_characteristic_request_url(@campaign, request), params: { decision: "approve" }
    assert request.reload.purchased?
    sign_in_as(@member.user)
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

  test "shop hides buying actions without XP and only offers affordable advances" do
    @sheet.update!(experience_points: 0)
    get campaign_character_sheet_url(@campaign)
    assert_select "#experience-shop .xp-shop-open", count: 0
    assert_select "#experience-shop form[action=?]", campaign_shop_purchases_path(@campaign), count: 0
    assert_select "#experience-shop .xp-investment-card", minimum: 12

    @sheet.update!(experience_points: 2)
    get campaign_character_sheet_url(@campaign)
    assert_select "#experience-shop .xp-shop-open", count: 1
    assert_select "#experience-shop form[action=?]", campaign_shop_purchases_path(@campaign), minimum: 1 do |forms|
      forms.each do |form|
        key = form.at_css('input[name="shop_purchase[item_key]"]')["value"]
        assert_operator 2 * (@sheet.aptitude_value(key) + 1), :<=, 2
      end
    end
  end

  private

  def purchase_level
    post campaign_shop_purchases_url(@campaign), params: { shop_purchase: {
      kind: "aptitude", item_key: "biology", expected_level: 2, request_token: SecureRandom.uuid
    } }
  end
end
