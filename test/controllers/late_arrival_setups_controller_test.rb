require "test_helper"

class LateArrivalSetupsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = Campaign.create!(name: "Entrada durante a campanha", status: :in_progress)
    @master = users(:one)
    @player = users(:two)
    @campaign.campaign_memberships.create!(user: @master, role: :master)
    @member = @campaign.campaign_memberships.create!(user: @player, role: :player, joined_after_start: true)
    @sheet = @member.create_character_sheet!(name: "Recém-chegado")
  end

  test "master configures complementary assets and player receives them once after normal creation" do
    sign_in_as(@master)
    get campaign_edit_late_arrival_setup_url(@campaign, membership_id: @member.id)
    assert_response :success
    configure("xp", additional_xp: 12)
    configure("add_catalog", catalog_key: "common:faca", quantity: 2, quality: 4, notes: "Presente")
    configure("confirm", additional_xp: 12)
    sign_in_as(@player)
    get edit_campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "p", text: "XP adicional: 12"
    complete
    assert_redirected_to campaign_url(@campaign)
    @sheet.reload
    assert @sheet.creation_completed?
    assert_equal 19, @sheet.experience_points
    assert @sheet.late_arrival_bonus_applied?
    assert_equal InventoryCatalog.initial_items(@sheet).size + 1, @sheet.current_inventory.size
    assert_equal 2, @sheet.current_inventory.last["quantity"]
    assert_equal 4, @sheet.current_inventory.last["quality"]
    entry = @sheet.history_entries.sole
    assert_equal @master, entry.actor
    assert_equal 7, entry.before_snapshot.dig("attributes", "experience_points")
    assert_equal true, entry.before_snapshot.dig("attributes", "creation_completed")
    assert_includes entry.change_lines.first, "+12 XP"
    @sheet.save!
    assert_equal 19, @sheet.reload.experience_points
    assert_equal 1, @sheet.history_entries.count
    assert_empty @member.collective_purpose_proposals
    assert_not @member.collective_purposes_available?
    sign_in_as(@master)
    configure("xp", additional_xp: 30)
    assert_equal 12, @member.reload.late_arrival_setup.additional_xp
    assert_match "já foi concluída", flash[:alert]
  end

  test "explicit confirmation is mandatory even with zero additional assets" do
    sign_in_as(@player)
    complete
    assert_response :unprocessable_entity
    assert_not @sheet.reload.creation_completed?
    sign_in_as(@master)
    configure("xp", additional_xp: 0)
    sign_in_as(@player)
    complete
    assert_response :unprocessable_entity
    sign_in_as(@master)
    configure("confirm", additional_xp: 0)
    sign_in_as(@player)
    complete
    assert_redirected_to campaign_url(@campaign)
    assert_equal 7, @sheet.reload.experience_points
  end

  test "changes invalidate confirmation and stale requests cannot duplicate equipment" do
    sign_in_as(@master)
    configure("confirm", additional_xp: 0)
    revision = @member.reload.late_arrival_setup.revision
    configure("add_custom", name: "Relíquia", quantity: 1, quality: 3, scarcity: 2, description: "Especial", effects: "Na mesa")
    assert_not @member.reload.late_arrival_setup.confirmed?
    patch endpoint, params: { operation: "add_custom", revision: revision, late_arrival_setup: { name: "Duplicata", quantity: 1, quality: 3 } }
    assert_match "mudou", flash[:alert]
    assert_equal 1, @member.reload.late_arrival_setup.items.size
    configure("add_custom", name: "Inválido", quantity: 1, quality: 3, scarcity: "abc")
    assert_match "Escassez inválida", flash[:alert]
    configure("add_catalog", catalog_key: "common:faca", quantity: 0, quality: 7)
    assert_equal 1, @member.reload.late_arrival_setup.items.size
    configure("xp", additional_xp: -1)
    assert_equal 0, @member.reload.late_arrival_setup.additional_xp
  end

  test "players and other campaign masters cannot configure assets" do
    sign_in_as(@player)
    get campaign_edit_late_arrival_setup_url(@campaign, membership_id: @member.id)
    assert_response :not_found
    configure("confirm", additional_xp: 0)
    assert_response :not_found
    other = Campaign.create!(name: "Outra mesa", status: :in_progress)
    other.campaign_memberships.create!(user: @player, role: :master)
    patch campaign_late_arrival_setup_url(other, membership_id: @member.id),
      params: { operation: "confirm", revision: "", late_arrival_setup: { additional_xp: 0 } }
    assert_response :not_found
    assert_nil @member.reload.late_arrival_setup
  end

  test "finished campaigns reject configuration and creation" do
    @campaign.finished!
    sign_in_as(@master)
    configure("confirm", additional_xp: 0)
    assert_match "em andamento", flash[:alert]
    assert_nil @member.reload.late_arrival_setup
    sign_in_as(@player)
    complete
    assert_redirected_to campaign_url(@campaign)
    assert_not @sheet.reload.creation_completed?
  end

  test "additional XP cannot bypass the initial budget and player cannot forge grant fields" do
    sign_in_as(@master)
    configure("xp", additional_xp: 100)
    configure("confirm", additional_xp: 100)
    sign_in_as(@player)
    complete(initial_aptitude_upgrades: { biology: 2, erudition: 2 })
    assert_response :unprocessable_entity
    assert_not @sheet.reload.creation_completed?
    complete(experience_points: 900, inventory_items: [], late_arrival_bonus_applied: true)
    assert_redirected_to campaign_url(@campaign)
    assert_equal 107, @sheet.reload.experience_points
  end


  test "restoring the state before the grant does not reopen creation or grant assets again" do
    sign_in_as(@master)
    configure("xp", additional_xp: 12)
    configure("confirm", additional_xp: 12)
    sign_in_as(@player)
    complete
    entry = @sheet.reload.history_entries.sole
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet, actor: @player, entry: entry)
    token = request.review_token(CharacterSheetSnapshot.capture(@sheet))
    assert_equal :reviewed, ReviewCharacterSheetRestoration.call(request: request, actor: @master, decision: "approve", token: token)
    assert @sheet.reload.creation_completed?
    assert_equal 7, @sheet.experience_points
    @sheet.save!
    assert_equal 7, @sheet.reload.experience_points
  end

  test "history failure rolls back completion and the additional grant" do
    sign_in_as(@master)
    configure("xp", additional_xp: 12)
    configure("confirm", additional_xp: 12)
    sign_in_as(@player)
    callback = -> { raise "history unavailable" }
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { complete }
    assert_not @sheet.reload.creation_completed?
    assert_not @sheet.late_arrival_bonus_applied?
    assert_empty @sheet.history_entries
  ensure
    CharacterSheetHistoryEntry.skip_callback(:create, :before, callback)
  end

  test "advanced stage can be approved during late creation and advances levels only once" do
    @sheet.update!(characteristic_keys: [ "estagio_avancado" ])
    sign_in_as(@master)
    configure("confirm", additional_xp: 0)
    patch campaign_approve_advanced_stage_url(@campaign, membership_id: @member.id)
    assert @sheet.reload.advanced_stage_approved?
    sign_in_as(@player)
    complete
    assert_redirected_to campaign_url(@campaign)
    assert_equal 2, @sheet.reload.assimilation_level
    assert_equal 8, @sheet.determination_level
    @sheet.save!
    assert_equal 2, @sheet.reload.assimilation_level
  end


  test "master can invite during play but cannot invite after campaign ends" do
    sign_in_as(@master)
    assert_difference("CampaignInvitation.count", 1) do
      post campaign_campaign_invitations_url(@campaign)
    end
    assert_redirected_to campaign_url(@campaign)
    get campaign_url(@campaign)
    assert_response :success
    assert_select "#late-arrivals a", text: "Ajustes de entrada"
    @campaign.finished!
    assert_no_difference("CampaignInvitation.count") do
      post campaign_campaign_invitations_url(@campaign)
    end
    assert_match "encerrada", flash[:alert]
  end

  private

  def endpoint
    campaign_late_arrival_setup_url(@campaign, membership_id: @member.id)
  end

  def configure(operation, **attributes)
    setup = @member.reload.late_arrival_setup || @member.build_late_arrival_setup(updated_by: @master)
    patch endpoint, params: { operation: operation, revision: setup.revision, late_arrival_setup: attributes }
  end

  def complete(**extra)
    patch campaign_character_sheet_url(@campaign), params: { complete: "true", character_sheet: {
      name: "Recém-chegado", age: 30, generation: "pre_collapse", significant_event: "A viagem", occupation: "Mecânico",
      initial_equipment_package: "sobrevivente", influence: 2, perception: 2, potency: 2, reaction: 1, resolution: 1, sagacity: 1,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1, security: 0,
      weapons: 0, athletics: 0, expression: 0, stealth: 0, manufacturing: 0, survival: 0,
      determination_level: 9, assimilation_level: 1,
      personal_purposes_attributes: [ { description: "Encontrar família" }, { description: "Construir abrigo" } ]
    }.merge(extra) }
  end
end
