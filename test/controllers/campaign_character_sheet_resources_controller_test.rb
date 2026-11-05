require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CampaignCharacterSheetResourcesControllerTest < ActionDispatch::IntegrationTest
  include ShopTestHelper
  setup do
    prepare_shop
    sign_in_as(@master.user)
  end

  test "master adjusts current resources with complete history and cannot forge XP or levels" do
    %w[health_points determination_points assimilation_points].each do |field|
      before = @sheet.reload.public_send(field)
      target = field == "health_points" ? 12 : 0
      assert_difference("CharacterSheetHistoryEntry.count", before == target ? 0 : 1) do
        patch resource_url, params: { character_sheet: { resource: field, value: target,
          expected_current: before&.to_s || "unknown", experience_points: 999, assimilation_level: 9 } }, as: :json
      end
      assert_response :success
      assert_equal target, @sheet.reload.public_send(field)
      assert_equal 100, @sheet.experience_points
      assert_equal 1, @sheet.assimilation_level
    end
    assert_equal @master.user, @sheet.history_entries.last!.actor
    assert_equal "12", response.parsed_body.fetch("resources").fetch("health_points").to_s
  end

  test "stale values invalid fields and excess points never change sheet" do
    before = @sheet.attributes
    patch resource_url, params: { character_sheet: { resource: "health_points", value: 10, expected_current: "stale" } }, as: :json
    assert_response :unprocessable_entity
    patch resource_url, params: { character_sheet: { resource: "experience_points", value: 10, expected_current: "100" } }, as: :json
    assert_response :unprocessable_entity
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      patch resource_url, params: { character_sheet: { resource: "health_points", value: @sheet.maximum_health + 1,
        expected_current: @sheet.health_points&.to_s || "unknown" } }, as: :json
    end
    assert_response :unprocessable_entity
    assert_equal before, @sheet.reload.attributes
  end

  test "master changes a maximum and the opposite side and points update together" do
    assert_difference("CharacterSheetHistoryEntry.count", 1) do
      patch resource_url, params: { character_sheet: { resource: "determination_level", value: 7,
        expected_current: @sheet.determination_level.to_s } }, as: :json
    end
    assert_response :success
    assert_equal [ 7, 3, 7, 3 ], @sheet.reload.attributes.values_at("determination_level", "assimilation_level", "determination_points", "assimilation_points")
    assert_equal "tug_adjustment", @sheet.history_entries.last.event_type
  end

  test "player foreign campaign draft and finished campaign cannot use master adjustment" do
    sign_in_as(@member.user)
    patch resource_url, params: {}, as: :json
    assert_response :not_found
    sign_in_as(@master.user)
    patch campaign_player_character_sheet_resources_url(campaigns(:two), membership_id: @member.id), params: {}, as: :json
    assert_response :not_found
    @campaign.finished!
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      patch resource_url, params: { character_sheet: { resource: "health_points", value: 10,
        expected_current: @sheet.health_points&.to_s || "unknown" } }, as: :json
    end
    assert_response :unprocessable_entity
    @sheet.update_columns(creation_completed: false)
    patch resource_url, params: {}, as: :json
    assert_response :not_found
  end

  private

  def resource_url
    campaign_player_character_sheet_resources_url(@campaign, membership_id: @member.id)
  end
end
