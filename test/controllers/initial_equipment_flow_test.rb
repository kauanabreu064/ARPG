require "test_helper"

class InitialEquipmentFlowTest < ActionDispatch::IntegrationTest
  setup do
    @sheet = character_sheets(:one)
    @campaign = @sheet.campaign_membership.campaign
    @campaign.character_creation!
    sign_in_as(@sheet.campaign_membership.user)
  end

  test "player saves and changes a package while drafting" do
    get edit_campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "select[name=?] option", "character_sheet[initial_equipment_package]", count: 10
    %w[desbravador nomade].each do |key|
      patch campaign_character_sheet_url(@campaign), params: { character_sheet: { initial_equipment_package: key } }
      assert_redirected_to edit_campaign_character_sheet_url(@campaign)
      assert_equal key, @sheet.reload.initial_equipment_package
      follow_redirect!
      assert_select "option[value=?][selected]", key, count: 1
    end
  end

  test "completion without package returns validation error and keeps entered values" do
    patch campaign_character_sheet_url(@campaign), params: {
      complete: "true", character_sheet: { name: "Minha personagem", initial_equipment_package: "" }
    }
    assert_response :unprocessable_entity
    assert_select "input[name=?][value=?]", "character_sheet[name]", "Minha personagem"
    assert_not @sheet.reload.creation_completed?
  end

  test "unknown package is rejected without changing the saved choice" do
    @sheet.update!(initial_equipment_package: "curandeiro")
    patch campaign_character_sheet_url(@campaign), params: { character_sheet: { initial_equipment_package: "inventado" } }
    assert_response :unprocessable_entity
    assert_equal "curandeiro", @sheet.reload.initial_equipment_package
  end
end
