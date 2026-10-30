require "test_helper"

class InitialArtifactFlowTest < ActionDispatch::IntegrationTest
  setup do
    @sheet = character_sheets(:one)
    @campaign = @sheet.campaign_membership.campaign
    @campaign.character_creation!
    @campaign.update!(initial_equipment_extras_allowed: true, initial_equipment_scarcity_limit: 1)
    sign_in_as(@sheet.campaign_membership.user)
  end

  test "filters by scarcity and persists and clears the choice" do
    get edit_campaign_character_sheet_url(@campaign)
    assert_select "select[name=?] option[value=faca_combate]", "character_sheet[initial_artifact_key]", count: 1
    assert_select "select[name=?] option[value=katana]", "character_sheet[initial_artifact_key]", count: 0
    choose("faca_combate")
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
    assert_equal "faca_combate", @sheet.reload.initial_artifact_key
    choose("")
    assert @sheet.reload.initial_artifact_key.blank?
  end

  test "rejects conflicts and forged out of ceiling choices without losing form data" do
    choose("katana")
    assert_response :unprocessable_entity
    assert @sheet.reload.initial_artifact_key.blank?
    choose("faca_combate", extras: %w[faca])
    assert_response :unprocessable_entity
    assert_select "option[value=faca_combate][selected]", count: 1
    assert @sheet.reload.initial_artifact_key.blank?
  end

  test "relic unlocks choices but cannot forge scarcity or authorization" do
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { characteristic_keys: %w[reliquia] }
    }
    get edit_campaign_character_sheet_url(@campaign)
    assert_select "option[value=katana]", count: 1
    choose("katana")
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
    @campaign.update!(initial_equipment_extras_allowed: false)
    choose("katana")
    assert_response :unprocessable_entity
    assert_equal "katana", @sheet.reload.initial_artifact_key
    choose("")
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
  end

  private

  def choose(key, extras: [])
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { initial_artifact_key: key, initial_extra_equipment_keys: extras }
    }
  end
end
