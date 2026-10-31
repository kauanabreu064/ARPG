require "test_helper"

class CharacterSheetReadingTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @sheet = @membership.character_sheet
    @sheet.update!(
      name: "Exploradora Lia", age: 30, initial_equipment_package: "sobrevivente", generation: :pre_collapse,
      significant_event: "Travessia do colapso", occupation: "Mecânica",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      personal_purposes_attributes: [ { description: "Encontrar minha família" } ],
      creation_completed: true
    )
    sign_in_as(@membership.user)
  end

  test "owner reads completed sheet in every campaign phase without changing it" do
    Campaign.statuses.each_key do |status|
      @campaign.update!(status: status)
      before = @sheet.attributes
      get campaign_character_sheet_url(@campaign)
      assert_response :success
      assert_select "h1", "Exploradora Lia"
      assert_select "dd", text: "Pré-Colapso"
      assert_select "dd", text: "Mecânica"
      assert_select "h2", text: "Instintos"
      assert_select "h2", text: "Conhecimentos"
      assert_select "h2", text: "Práticas"
      assert_select "#personal-purposes li", text: "Encontrar minha família"
      assert_select "#collective-purposes p", text: "A adesão coletiva ainda não foi confirmada."
      assert_select "#resources form", count: status == "in_progress" ? 1 : 0
      assert_select "form[action=?]", campaign_character_sheet_path(@campaign), count: 0
      assert_equal before, @sheet.reload.attributes
      get campaign_url(@campaign)
      assert_select "a[href=?]", campaign_character_sheet_path(@campaign), text: "Consultar ficha"
    end
  end

  test "all eighteen aptitudes are shown with their actual values" do
    @sheet.update!(influence: 4, biology: 3, weapons: 4)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    {
      "Influência" => 4, "Percepção" => 2, "Potência" => 2,
      "Reação" => 1, "Resolução" => 1, "Sagacidade" => 1,
      "Biologia" => 3, "Erudição" => 2, "Engenharia" => 1,
      "Geografia" => 1, "Medicina" => 1, "Segurança" => 0,
      "Armas" => 4, "Atletismo" => 0, "Expressão" => 0,
      "Furtividade" => 0, "Manufatura" => 0, "Sobrevivência" => 0
    }.each do |label, value|
      assert_select "dt", text: label do |elements|
        assert_equal value.to_s, elements.first.next_element.text.strip
      end
    end
  end

  test "missing resources are not mistaken for death or zero" do
    @sheet.update!(health_points: nil, determination_points: nil, assimilation_points: nil)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#resources dd", text: "Não informado"
    assert_select "#resources dd", text: "Não informada / 24"
    assert_select "#resources dd", text: "Morto", count: 0
  end

  test "completed character cannot be changed through creation endpoints" do
    get edit_campaign_character_sheet_url(@campaign)
    assert_redirected_to campaign_character_sheet_url(@campaign)
    before = @sheet.attributes
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { name: "Alterado", potency: 5 }
    }
    assert_redirected_to campaign_character_sheet_url(@campaign)
    assert_equal before, @sheet.reload.attributes
  end

  test "completed sheet displays selected characteristics and remaining experience" do
    @sheet.update!(characteristic_keys: %w[piloto frugal], experience_points: 4)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#characteristics li", count: 2
    assert_select "#characteristics li", text: /Piloto/
    assert_select "#characteristics li", text: /Frugal/
    assert_select "#resources dd", text: "4"
  end

  test "consultation displays upgraded knowledge instead of base allocation" do
    @sheet.update!(initial_aptitude_upgrades: { biology: 1 }, experience_points: 1)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "dt", text: "Biologia" do |elements|
      assert_equal "3", elements.first.next_element.text.strip
    end
    assert_select "#resources dd", text: "1"
  end

  test "consultation shows the chosen package and handles older sheets without one" do
    @sheet.update!(initial_equipment_package: "nomade")
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#initial-equipment", count: 0
    @sheet.update!(initial_equipment_package: nil)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#initial-equipment", count: 0
    assert_select "#initial-equipment li", count: 0
  end

  test "granted extras remain visible on completed sheet after rules change" do
    @sheet.update!(initial_extra_equipment_keys: %w[faca faca curativos])
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#extra-equipment", count: 0
    patch campaign_character_sheet_url(@campaign), params: {
      character_sheet: { initial_extra_equipment_keys: %w[bussola] }
    }
    assert_equal %w[faca faca curativos], @sheet.reload.initial_extra_equipment_keys
  end

  test "completed sheet displays artifact and relic without granting edit access" do
    @sheet.update!(initial_artifact_key: "katana", characteristic_keys: %w[reliquia])
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#initial-artifact", count: 0
    patch campaign_character_sheet_url(@campaign), params: { character_sheet: { initial_artifact_key: "granada" } }
    assert_equal "katana", @sheet.reload.initial_artifact_key
  end

  test "shows current resources including zero rather than initialization values" do
    @sheet.update!(health_points: 0, determination_points: 0, assimilation_points: 0, experience_points: 12)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#resources dd", text: "0 / 24"
    assert_select "#resources dd", text: "Morto"
    assert_select "#resources dd", text: "0 / 9"
    assert_select "#resources dd", text: "0 / 1"
    assert_select "#resources dd", text: "12"
  end

  test "draft and missing sheets redirect to campaign" do
    @sheet.update!(creation_completed: false)
    get campaign_character_sheet_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
    get campaign_url(@campaign)
    assert_select "a[href=?]", campaign_character_sheet_path(@campaign), count: 0
    @sheet.destroy!
    get campaign_character_sheet_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
  end

  test "master cannot read a player's sheet through this route" do
    @membership.update!(role: :master)
    get campaign_character_sheet_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
  end

  test "outsider cannot read another campaign and supplied sheet ids are ignored" do
    get campaign_character_sheet_url(campaigns(:two))
    assert_response :not_found
    get campaign_character_sheet_url(@campaign), params: { id: character_sheets(:two).id }
    assert_response :success
    assert_select "h1", "Exploradora Lia"
  end

  test "anonymous visitor must sign in" do
    sign_out
    get campaign_character_sheet_url(@campaign)
    assert_redirected_to new_session_url
  end

  test "character text is escaped" do
    @sheet.update!(name: "<script>alert(1)</script>", significant_event: "<script>alert(2)</script>")
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "h1", text: "<script>alert(1)</script>"
    assert_select "h1 script", count: 0
    assert_select "dd script", count: 0
  end
  test "purpose cycle notice follows the player's pending step" do
    @campaign.in_progress!
    cycle = @campaign.purpose_cycles.create!(number: 2, started_by: @membership.user, request_token: SecureRandom.uuid)
    participant = cycle.participants.create!(campaign_membership: @membership, role: :player)
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-cycle-notice a", text: "Enviar proposta →"
    assert_select ".sheet-toolbar a[href=?]", campaign_purpose_cycles_path(@campaign), count: 0

    participant.update!(description: "Proteger o refúgio", submitted_at: Time.current)
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-cycle-notice", count: 0

    cycle.choosing!
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-cycle-notice a", text: "Escolher propósito →"

    participant.update!(confirmed_at: Time.current)
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-cycle-notice", count: 0
  end
  test "assimilation action appears below tug only for active events" do
    @campaign.in_progress!
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-assimilation-pending", count: 0
    assert_select ".sheet-toolbar a[href=?]", campaign_assimilation_events_path(@campaign), count: 0
    event = @sheet.assimilation_events.create!(started_by: @membership.user, kind: :advancement, level: 2, request_token: SecureRandom.uuid, before_levels: {}, after_levels: {})
    %w[awaiting_roll awaiting_cards shopping].each do |status|
      event.update!(status: status)
      get campaign_character_sheet_url(@campaign)
      assert_select ".sheet-tug .sheet-assimilation-pending a[href=?]", campaign_assimilation_event_path(@campaign, event)
    end
    %w[completed cancelled reverted].each do |status|
      event.update!(status: status)
      get campaign_character_sheet_url(@campaign)
      assert_select ".sheet-assimilation-pending", count: 0
    end
  end
end
