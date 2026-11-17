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
    assert_select "a[href=?]", edit_campaign_character_sheet_resources_path(@campaign), count: 0
    assert_select "form[data-resource-adjustment]", count: 1
    assert_select "#resources button[data-resource-picker]", count: 3
    assert_select ".sheet-tug .tug-current-button[data-resource-picker]", count: 2
    assert_select ".sheet-tug .tug-symbol-button[data-resource-position]", count: 20
    get edit_campaign_character_sheet_resources_url(@campaign)
    assert_redirected_to campaign_character_sheet_url(@campaign, anchor: "resources")
    follow_redirect!
    assert_select "form[data-resource-adjustment]", count: 1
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

  test "player changes Cabo de Guerra limits and current points follow the difference" do
    assert_difference("CharacterSheetHistoryEntry.count", 1) do
      patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: {
        resource: "assimilation_level", value: 2, expected_current: 1 } }, as: :json
    end
    assert_response :success
    assert_equal [ 8, 2, 8, 2 ], @sheet.reload.attributes.values_at("determination_level", "assimilation_level", "determination_points", "assimilation_points")
    assert_equal "tug_adjustment", @sheet.history_entries.last.event_type
    assert_includes @sheet.history_entries.last.change_lines, "Limite de Assimilação: 1 → 2"
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: {
      resource: "assimilation_level", value: 3, expected_current: 1 } }, as: :json
    assert_response :unprocessable_entity
    assert_equal 2, @sheet.reload.assimilation_level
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

  test "inline damage is atomic, records history and cannot overspend determination" do
    assert_difference("CharacterSheetHistoryEntry.count", 1) do
      patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "health_points" }, amount: "5", direction: "-1" }, as: :json
    end
    assert_response :success
    assert_equal 19, @sheet.reload.health_points
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "health_points", delta: "-99" } }, as: :json
    assert_response :success
    assert_equal 0, @sheet.reload.health_points

    assert_no_difference("CharacterSheetHistoryEntry.count") do
      patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "determination_points", delta: "-99" } }, as: :json
    end
    assert_response :unprocessable_entity
    assert_equal 9, @sheet.reload.determination_points
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "experience_points", delta: "10" } }, as: :json
    assert_response :unprocessable_entity
    assert_equal 7, @sheet.reload.experience_points
  end

  test "invalid inline quantities do not change any resources" do
    %w[0 -1 1.5 text].each do |amount|
      patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "health_points" }, amount: amount, direction: "-1" }, as: :json
      assert_response :unprocessable_entity
      assert_equal 24, @sheet.reload.health_points
    end
  end

  test "tug symbols reflect current points rather than maximum levels" do
    @sheet.update!(determination_points: 3, assimilation_points: 0)
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-tug .tug-red.active", count: 3
    assert_select ".sheet-tug .tug-blue.active", count: 0
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "determination_points", delta: "-1" } }, as: :json
    assert_response :success
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-tug .tug-red.active", count: 2
    assert_select ".sheet-tug .tug-current-red", text: "2"
    assert_select ".sheet-tug-heading h2", text: /Determinação 9/
  end

  test "symbol positions recover through the clicked point and spend from it onward" do
    @sheet.update!(determination_points: 3, assimilation_points: 1)
    get campaign_character_sheet_url(@campaign)
    assert_select '[data-resource-position="determination_points"][data-resource-target="1"]:not([disabled])'
    assert_select '[data-resource-position="determination_points"][data-resource-target="6"]:not([disabled])'
    assert_select '[data-resource-position="assimilation_points"]:not([disabled])', count: 1
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "determination_points", expected_current: "3" }, amount: "3", direction: "1" }, as: :json
    assert_response :success
    assert_equal 6, @sheet.reload.determination_points
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "determination_points", expected_current: "3" }, amount: "2", direction: "-1" }, as: :json
    assert_response :unprocessable_entity
    assert_equal 6, @sheet.reload.determination_points
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { resource: "determination_points", expected_current: "6" }, amount: "5", direction: "-1" }, as: :json
    assert_response :success
    assert_equal 1, @sheet.reload.determination_points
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

  test "a prévia usa as regras da ficha e não grava nada" do
    @sheet.update_columns(health_points: 18, determination_points: 4, determination_level: 5, assimilation_points: 3, assimilation_level: 5)
    get preview_campaign_character_sheet_resources_url(@campaign), params: { resource: "health_points", delta: "-5" }
    data = response.parsed_body
    assert_equal [ 18, 13 ], [ data["current"], data["target"] ]
    assert_equal @sheet.reload.maximum_health, data["maximum"]
    assert data["valid"]
    assert_equal "Saudável", data["condition_before"] if @sheet.health_level == 6
    assert_not_equal data["condition_before"], data["condition_after"] if @sheet.health_per_level > 0 && (18.fdiv(@sheet.health_per_level).ceil != 13.fdiv(@sheet.health_per_level).ceil)
    assert_equal 18, @sheet.reload.health_points
  end

  test "a prévia recusa passar dos limites e explica as regras de Determinação e Assimilação" do
    @sheet.update_columns(determination_points: 2, determination_level: 5, assimilation_points: 3, assimilation_level: 5)
    get preview_campaign_character_sheet_resources_url(@campaign), params: { resource: "determination_points", delta: "-9" }
    assert_not response.parsed_body["valid"]
    assert_match(/pontos suficientes/, response.parsed_body["error"])
    get preview_campaign_character_sheet_resources_url(@campaign), params: { resource: "determination_points", delta: "4" }
    assert_not response.parsed_body["valid"]
    assert_match(/máximo/, response.parsed_body["error"])
    get preview_campaign_character_sheet_resources_url(@campaign), params: { resource: "determination_points", delta: "-2" }
    assert response.parsed_body["valid"]
    assert_match(/Suscetível/, response.parsed_body["notes"].join)
    assert_equal 5, response.parsed_body["level"]
    get preview_campaign_character_sheet_resources_url(@campaign), params: { resource: "assimilation_points", delta: "-3" }
    assert_match(/não aumenta o Nível/, response.parsed_body["notes"].join)
    assert_equal 5, @sheet.reload.assimilation_level
  end

  test "recurso inválido na prévia é recusado" do
    get preview_campaign_character_sheet_resources_url(@campaign), params: { resource: "xp", delta: "1" }
    assert_response :unprocessable_entity
  end

  test "o gerenciador único aparece uma vez e os atalhos do cabeçalho abrem o mesmo componente" do
    get campaign_character_sheet_url(@campaign)
    assert_select "dialog[data-resource-modal]", count: 1
    assert_select "[data-vital] button.vital-button[data-resource-picker]", count: 3
    assert_select "[data-rm-quick]", count: 4
    assert_select "button[data-rm-confirm][name=direction]", count: 1
  end
end
