require "test_helper"

class InitialExtraEquipmentFlowTest < ActionDispatch::IntegrationTest
  setup do
    @sheet = character_sheets(:one)
    @campaign = @sheet.campaign_membership.campaign
    @campaign.character_creation!
    @campaign.update!(initial_equipment_extras_allowed: true, initial_equipment_scarcity_limit: 2)
    sign_in_as(@sheet.campaign_membership.user)
  end

  test "player sees permitted items saves and clears selection" do
    get edit_campaign_character_sheet_url(@campaign)
    assert_select "#extra_equipment_0 option[value=faca]", count: 1
    assert_select "#extra_equipment_0 option[value=bussola]", count: 0
    choose(%w[faca curativos])
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
    assert_equal %w[faca curativos], @sheet.reload.initial_extra_equipment_keys
    choose([ "", "", "" ])
    assert_equal [], @sheet.reload.initial_extra_equipment_keys
  end

  test "server rejects disabled or forged rarity choices" do
    choose(%w[bussola])
    assert_response :unprocessable_entity
    assert_equal [], @sheet.reload.initial_extra_equipment_keys
    @campaign.update!(initial_equipment_extras_allowed: false)
    choose(%w[faca])
    assert_response :unprocessable_entity
    assert_equal [], @sheet.reload.initial_extra_equipment_keys
  end

  test "reduced ceiling retains invalid draft choices so player can remove them" do
    @sheet.update!(initial_extra_equipment_keys: %w[curativos])
    @campaign.update!(initial_equipment_scarcity_limit: 1)
    choose(%w[curativos])
    assert_response :unprocessable_entity
    assert_select "#extra_equipment_0 option[value=curativos][selected]", count: 1
    choose([ "" ])
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
  end

  private

  def choose(keys)
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { initial_extra_equipment_keys: keys }
    }
  end
end
