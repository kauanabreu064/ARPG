require "test_helper"

class CharacteristicApprovalsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @player = campaign_memberships(:one)
    @campaign = @player.campaign
    @campaign.character_creation!
    @master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    @sheet = @player.character_sheet
    @sheet.update!(characteristic_keys: %w[estagio_avancado])
  end

  test "only campaign master can approve" do
    sign_in_as(@player.user)
    approve
    assert_redirected_to campaign_url(@campaign)
    assert_not @sheet.reload.advanced_stage_approved?
    sign_in_as(@master.user)
    approve
    assert_redirected_to campaign_url(@campaign)
    assert @sheet.reload.advanced_stage_approved?
    assert_equal 1, @sheet.assimilation_level
  end

  test "master cannot approve players from another campaign or after start" do
    sign_in_as(@master.user)
    patch campaign_approve_advanced_stage_url(@campaign, membership_id: campaign_memberships(:two).id)
    assert_response :not_found
    @campaign.in_progress!
    approve
    assert_not @sheet.reload.advanced_stage_approved?
  end

  test "player saves characteristics and cannot forge approval or experience" do
    sign_in_as(@player.user)
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { characteristic_keys: [ "", "piloto", "frugal" ],
        experience_points: 999, advanced_stage_approved: true }
    }
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
    assert_equal %w[piloto frugal], @sheet.reload.characteristic_keys
    assert_equal 4, @sheet.experience_points
    assert_not @sheet.advanced_stage_approved?
    get edit_campaign_character_sheet_url(@campaign)
    assert_select "input[type=checkbox][value=piloto][checked]", count: 1
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { characteristic_keys: [ "" ] }
    }
    assert_equal [], @sheet.reload.characteristic_keys
    assert_equal 7, @sheet.experience_points
  end

  test "invalid prerequisites render 422 with selection retained" do
    sign_in_as(@player.user)
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { characteristic_keys: [ "artes_marciais" ] }
    }
    assert_response :unprocessable_entity
    assert_select "input[value=artes_marciais][checked]", count: 1
    assert_equal %w[estagio_avancado], @sheet.reload.characteristic_keys
  end

  test "player saves upgrades and invalid spending retains the draft form" do
    sign_in_as(@player.user)
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { characteristic_keys: [ "" ], initial_aptitude_upgrades: { biology: "2" } }
    }
    assert_redirected_to edit_campaign_character_sheet_url(@campaign)
    assert_equal 2, @sheet.reload.aptitude_value(:biology)
    assert_equal 1, @sheet.experience_points
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { initial_aptitude_upgrades: { biology: "3" } }
    }
    assert_response :unprocessable_entity
    assert_select "input[id=upgrade_biology][value='3']", count: 1
    assert_equal 2, @sheet.reload.aptitude_value(:biology)
  end

  private

  def approve
    patch campaign_approve_advanced_stage_url(@campaign, membership_id: @player.id)
  end
end
