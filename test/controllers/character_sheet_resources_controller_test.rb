require "test_helper"

class CharacterSheetResourcesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @campaign.in_progress!
    @sheet = @membership.character_sheet
    @sheet.update!(name: "Lia", age: 30, generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso", initial_equipment_package: "sobrevivente",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      personal_purposes_attributes: [ { description: "Abrigo" } ], creation_completed: true)
    sign_in_as(@membership.user)
  end

  test "player updates resources and sees persisted values and notice" do
    get campaign_character_sheet_url(@campaign)
    assert_select "a[href=?]", edit_campaign_character_sheet_resources_path(@campaign), count: 1
    get edit_campaign_character_sheet_resources_url(@campaign)
    assert_response :success
    assert_select "input[type=number]", count: 3
    save_resources(health_points: 5, determination_points: 3, assimilation_points: 0)
    assert_redirected_to campaign_character_sheet_url(@campaign)
    assert_equal [ 5, 3, 0 ], @sheet.reload.attributes.values_at("health_points", "determination_points", "assimilation_points")
    assert_equal 7, @sheet.experience_points
    follow_redirect!
    assert_select "p", text: "Recursos atualizados."
    assert_select "#resources dd", text: "5 / 24"
  end

  test "zero and recovery to maxima are allowed" do
    save_resources(health_points: 0, determination_points: 0, assimilation_points: 0)
    assert_redirected_to campaign_character_sheet_url(@campaign)
    assert_equal 0, @sheet.reload.health_points
    save_resources(health_points: 24, determination_points: 9, assimilation_points: 1)
    assert_redirected_to campaign_character_sheet_url(@campaign)
    assert_equal [ 24, 9, 1 ], @sheet.reload.attributes.values_at("health_points", "determination_points", "assimilation_points")
  end

  test "invalid inputs are rejected atomically and remain in form" do
    [ { health_points: 25 }, { determination_points: 10 }, { assimilation_points: 2 },
      { health_points: -1 }, { health_points: "1.5" }, { determination_points: "" },
      { assimilation_points: "abc" } ].each do |invalid|
      before = @sheet.reload.attributes
      save_resources({ health_points: 12, determination_points: 5, assimilation_points: 1 }.merge(invalid))
      assert_response :unprocessable_entity
      assert_select "form", count: 1
      assert_equal before, @sheet.reload.attributes
    end
  end

  test "cannot change experience attributes levels or creation status" do
    save_resources(health_points: 8, experience_points: 999, potency: 5, name: "Forjado",
      determination_level: 10, assimilation_level: 0, creation_completed: false,
      initial_equipment_package: "nomade", initial_extra_equipment_keys: %w[faca])
    assert_redirected_to campaign_character_sheet_url(@campaign)
    @sheet.reload
    assert_equal 8, @sheet.health_points
    assert_equal 7, @sheet.experience_points
    assert_equal 2, @sheet.potency
    assert_equal "Lia", @sheet.name
    assert_equal [ 9, 1 ], [ @sheet.determination_level, @sheet.assimilation_level ]
    assert @sheet.creation_completed?
    assert_equal "sobrevivente", @sheet.initial_equipment_package
    assert_equal [], @sheet.initial_extra_equipment_keys
  end

  test "preparation and finished campaigns cannot edit resources" do
    %i[character_creation finished].each do |status|
      @campaign.update!(status: status)
      get campaign_character_sheet_url(@campaign)
      assert_select "a[href=?]", edit_campaign_character_sheet_resources_path(@campaign), count: 0
      assert_resources_locked
    end
  end

  test "master draft and missing sheet cannot edit resources" do
    @membership.update!(role: :master)
    assert_resources_locked
    @membership.update!(role: :player)
    @sheet.update!(creation_completed: false)
    assert_resources_locked
    @sheet.destroy!
    get edit_campaign_character_sheet_resources_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
  end

  test "cannot access another campaign or choose another sheet id" do
    get edit_campaign_character_sheet_resources_url(campaigns(:two))
    assert_response :not_found
    patch campaign_character_sheet_resources_url(campaigns(:two)), params: { character_sheet: { health_points: 1 } }
    assert_response :not_found
    foreign = character_sheets(:two)
    assert_nil foreign.health_points
    save_resources(health_points: 3, id: foreign.id)
    assert_equal 3, @sheet.reload.health_points
    assert_nil foreign.reload.health_points
  end

  test "anonymous visitor must sign in" do
    sign_out
    get edit_campaign_character_sheet_resources_url(@campaign)
    assert_redirected_to new_session_url
    save_resources(health_points: 2)
    assert_redirected_to new_session_url
  end

  private

  def save_resources(attributes)
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: attributes }
  end

  def assert_resources_locked
    before = @sheet.reload.attributes
    get edit_campaign_character_sheet_resources_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
    save_resources(health_points: 1)
    assert_redirected_to campaign_url(@campaign)
    assert_equal before, @sheet.reload.attributes
  end
end
