require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CharacterAptitudesControllerTest < ActionDispatch::IntegrationTest
  include ShopTestHelper
  setup do
    prepare_shop
    sign_in_as(@member.user)
  end

  def adjust(attribute, value, expected, reason: "Anomorfia")
    patch campaign_character_aptitudes_path(@campaign, membership_id: @member.id), params: {
      aptitude: { attribute: attribute, value: value, expected_current: expected, reason: reason }
    }, as: :json
  end

  test "potency growth adds current health while preserving damage and cannot heal twice on resubmit" do
    @sheet.update!(health_points: @sheet.maximum_health - 5)
    old_health = @sheet.health_points
    old_maximum = @sheet.maximum_health
    adjust("potency", 3, 2)
    assert_response :success
    assert_equal old_maximum + 6, @sheet.reload.maximum_health
    assert_equal old_health + 6, @sheet.health_points
    assert_equal 5, @sheet.maximum_health - @sheet.health_points
    assert_equal [ old_health, old_health + 6 ], @sheet.history_entries.last.resource_changes["health_points"]
    adjust("potency", 3, 2)
    assert_response :unprocessable_entity
    assert_equal old_health + 6, @sheet.reload.health_points
  end

  test "resolution adjustment does not add current health" do
    old_health = @sheet.health_points
    adjust("resolution", 2, 1)
    assert_response :success
    assert_equal old_health, @sheet.reload.health_points
  end

  test "player applies and reverses a persistent effect without spending XP or duplicating bonuses" do
    original_health = @sheet.health_points
    assert_difference "CharacterSheetHistoryEntry.count", 1 do
      assert_no_difference "ShopPurchase.count" do
        adjust("potency", 1, 2)
      end
    end
    assert_response :success
    assert_equal 1, @sheet.reload.aptitude_value("potency")
    assert_equal 2, @sheet.potency
    assert_equal 100, @sheet.experience_points
    assert_equal @sheet.maximum_health, @sheet.health_points
    assert_operator @sheet.health_points, :<, original_health
    entry = @sheet.history_entries.last!
    assert_equal original_health, entry.before_snapshot.dig("attributes", "health_points")
    assert_match(/−1 de Potência/, entry.change_lines.first)
    assert_includes entry.change_lines, "Anomorfia"
    get campaign_character_sheet_history_path(@campaign, membership_id: @member.id)
    assert_response :success
    assert_select ".history-decrease", text: /Potência/
    adjust("potency", 2, 1, reason: "Efeito encerrado na mesa")
    assert_response :success
    assert_empty @sheet.reload.manual_aptitude_adjustments
    assert_equal 100, @sheet.experience_points
  end

  test "master adjusts learned aptitudes while retaining automatic bonuses and bought levels" do
    buy_level("biology")
    @sheet.update!(mutation_bonuses: { "biology" => 1 })
    sign_in_as(@master.user)
    adjust("biology", 3, 4, reason: "Efeito de carta")
    assert_response :success
    assert_equal 3, @sheet.reload.aptitude_value("biology")
    assert_equal 1, @sheet.campaign_upgrade_count("biology")
    assert_equal 1, @sheet.mutation_bonus("biology")
    assert_equal 94, @sheet.experience_points
    assert_equal 2, @sheet.biology
    get campaign_player_character_sheet_path(@campaign, membership_id: @member.id)
    assert_select "[data-aptitude-picker]", count: 18
  end

  test "stale repeated adjustment cannot apply twice" do
    adjust("potency", 1, 2)
    assert_response :success
    assert_no_difference "CharacterSheetHistoryEntry.count" do
      adjust("potency", 1, 2)
    end
    assert_response :unprocessable_entity
    assert_equal 1, @sheet.reload.aptitude_value("potency")
  end

  test "invalid field range or missing justification never changes the sheet" do
    [ [ "experience_points", 99, 100 ], [ "potency", 0, 2 ], [ "biology", 99, 2 ] ].each do |attribute, value, expected|
      adjust(attribute, value, expected)
      assert_response :unprocessable_entity
    end
    adjust("potency", 1, 2, reason: "")
    assert_response :unprocessable_entity
    assert_empty @sheet.reload.manual_aptitude_adjustments
    assert_equal 100, @sheet.experience_points
  end

  test "only owner and master of this campaign may adjust a sheet" do
    stranger = User.create!(email_address: "aptitude-stranger@example.com", password: "password")
    @campaign.campaign_memberships.create!(user: stranger, role: :player)
    sign_in_as(stranger)
    adjust("potency", 1, 2)
    assert_response :not_found
    sign_in_as(@master.user)
    patch campaign_character_aptitudes_path(campaigns(:two), membership_id: @member.id), params: {
      aptitude: { attribute: "potency", value: 1, expected_current: 2, reason: "Carta" }
    }, as: :json
    assert_response :not_found
    assert_empty @sheet.reload.manual_aptitude_adjustments
  end

  test "finished campaigns and draft sheets cannot be adjusted" do
    @campaign.finished!
    adjust("potency", 1, 2)
    assert_response :unprocessable_entity
    get campaign_character_sheet_path(@campaign)
    assert_select "[data-aptitude-picker]", count: 0
    @campaign.in_progress!
    @sheet.update_column(:creation_completed, false)
    adjust("potency", 1, 2)
    assert_response :unprocessable_entity
  end

  test "approved restoration clears effects absent from an older snapshot" do
    adjust("potency", 1, 2)
    entry = @sheet.history_entries.last!
    old_snapshot = entry.before_snapshot.deep_dup
    old_snapshot.fetch("attributes").delete("manual_aptitude_adjustments")
    entry.update!(before_snapshot: old_snapshot)
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, entry: entry, actor: @member.user)
    snapshot = CharacterSheetSnapshot.capture(@sheet)
    result = ReviewCharacterSheetRestoration.call(request: request, actor: @master.user,
      decision: "approve", token: request.review_token(snapshot))
    assert_equal :reviewed, result
    assert_empty @sheet.reload.manual_aptitude_adjustments
    assert_equal 2, @sheet.aptitude_value("potency")
    assert_equal 100, @sheet.experience_points
  end
end
