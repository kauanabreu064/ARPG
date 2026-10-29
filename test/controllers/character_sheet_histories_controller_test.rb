require "test_helper"

class CharacterSheetHistoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @campaign.in_progress!
    @master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    @sheet = @membership.character_sheet
    @sheet.update!(name: "Lia", age: 30, generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso", initial_equipment_package: "nomade",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      characteristic_keys: %w[piloto], initial_aptitude_upgrades: { biology: 1 },
      personal_purposes_attributes: [ { description: "Encontrar abrigo" } ], creation_completed: true)
    sign_in_as(@membership.user)
  end

  test "resource update records actor delta and complete before state" do
    before = @sheet.reload.attributes.as_json
    assert_difference("CharacterSheetHistoryEntry.count", 1) { update_health(19) }
    assert_redirected_to campaign_character_sheet_url(@campaign)
    entry = @sheet.history_entries.last!
    assert_equal @membership.user, entry.actor
    assert_equal [ "−5 de Saúde (24 → 19)" ], entry.change_lines
    assert_equal before, entry.before_snapshot.fetch("attributes")
    assert_equal 3, entry.before_snapshot.dig("presentation", "aptitudes", "biology")
    assert_equal "Nômade", entry.before_snapshot.dig("presentation", "equipment_package", "name")
    assert_equal "Piloto", entry.before_snapshot.dig("presentation", "characteristics", 0, "name")
    assert_equal 2, entry.before_snapshot.fetch("personal_purposes").size
    assert entry.before_snapshot.key?("collective_proposals")
    assert entry.before_snapshot.key?("collective_selection")
    assert_equal 19, @sheet.reload.health_points
  end

  test "multiple resources share one before snapshot and list their deltas" do
    assert_difference("CharacterSheetHistoryEntry.count", 1) do
      patch campaign_character_sheet_resources_url(@campaign), params: {
        character_sheet: { health_points: 20, determination_points: 7, assimilation_points: 0 }
      }
    end
    assert_redirected_to campaign_character_sheet_url(@campaign)
    entry = @sheet.history_entries.last!
    assert_equal [ "−4 de Saúde (24 → 20)", "−2 de Determinação (9 → 7)", "−1 de Assimilação (1 → 0)" ], entry.change_lines
    update_health(22)
    assert_equal [ "+2 de Saúde (20 → 22)" ], @sheet.history_entries.last!.change_lines
  end

  test "invalid and unchanged updates produce no entries" do
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      update_health(25)
      assert_response :unprocessable_entity
      update_health(24)
      assert_redirected_to campaign_character_sheet_url(@campaign)
    end
    assert_equal 24, @sheet.reload.health_points
  end

  test "history failure rolls back resources" do
    failing_history = Object.new
    def failing_history.create!(**)
      raise ActiveRecord::StatementInvalid, "Simulated history storage failure"
    end
    @sheet.define_singleton_method(:history_entries) { failing_history }
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      assert_raises(ActiveRecord::StatementInvalid) do
        UpdateCharacterSheetResources.call(sheet: @sheet, actor: @membership.user, attributes: { health_points: 19 })
      end
    end
    assert_equal 24, @sheet.reload.health_points
  end

  test "stale sheet instances capture the persisted predecessor" do
    stale = CharacterSheet.find(@sheet.id)
    update_health(19)
    assert UpdateCharacterSheetResources.call(sheet: stale, actor: @membership.user, attributes: { health_points: 15 })
    entry = @sheet.history_entries.last!
    assert_equal [ 19, 15 ], entry.resource_changes.fetch("health_points")
    assert_equal 19, entry.before_snapshot.dig("attributes", "health_points")
  end

  test "old version stays readable after sheet purposes and equipment change" do
    update_health(19)
    entry = @sheet.history_entries.last!
    @sheet.reload.update!(name: "Nome novo", experience_points: 5, initial_equipment_package: "curandeiro")
    @sheet.personal_purposes.find_by!(description: "Encontrar abrigo").update!(description: "Outro objetivo")
    before = @sheet.reload.attributes
    get entry_url(entry)
    assert_response :success
    assert_select "h1", text: "Lia"
    assert_select "#resources dd", text: "24 / 24"
    assert_select "#resources dd", text: "0"
    assert_select "#initial-equipment h3", text: "Pacote Nômade"
    assert_select "#personal-purposes li", text: "Encontrar abrigo"
    assert_select "#characteristics li", text: /Piloto/
    assert_select "form[action=?]", campaign_character_sheet_restoration_requests_path(@campaign), count: 1
    assert_select "input[type=number]", count: 0
    assert_select "a[href=?]", edit_campaign_character_sheet_resources_path(@campaign), count: 0
    assert_equal before, @sheet.reload.attributes
  end

  test "confirmed collective purposes are frozen with their historical descriptions" do
    @campaign.character_creation!
    own = @membership.collective_purpose_proposals.first!
    other = @master.collective_purpose_proposals.create!(description: "Meta coletiva antiga")
    @membership.update!(collective_proposals_submitted_at: Time.current)
    @master.update!(collective_proposals_submitted_at: Time.current)
    assert @membership.save_collective_selection(other.id, confirm: true)
    @campaign.in_progress!
    update_health(19)
    entry = @sheet.history_entries.last!
    assert_not_nil entry.before_snapshot["collective_selection"]
    assert_equal 2, entry.before_snapshot["collective_purposes"].size
    own.update!(description: "Meta própria nova")
    other.update!(description: "Meta coletiva nova")
    get entry_url(entry)
    assert_response :success
    assert_select "#collective-purposes li", text: "Meta coletiva antiga — Inerte"
    assert_select "#collective-purposes li", text: /Meta coletiva nova/, count: 0
  end

  test "owner and campaign master can consult history" do
    update_health(19)
    entry = @sheet.history_entries.last!
    get history_url
    assert_response :success
    assert_select "a[href=?]", URI(entry_url(entry)).request_uri, text: "−5 de Saúde (24 → 19)"
    sign_in_as(@master.user)
    get history_url
    assert_response :success
    get entry_url(entry)
    assert_response :success
  end

  test "other players other campaigns and forged entry ids are denied" do
    update_health(19)
    entry = @sheet.history_entries.last!
    user = User.create!(email_address: "history-other@example.com", password: "password")
    @campaign.campaign_memberships.create!(user: user, role: :player)
    sign_in_as(user)
    get history_url
    assert_response :not_found
    get entry_url(entry)
    assert_response :not_found
    sign_in_as(@membership.user)
    get campaign_character_sheet_history_entry_url(campaigns(:two), membership_id: campaign_memberships(:two).id, id: entry.id)
    assert_response :not_found
    get entry_url(entry, id: entry.id + 10000)
    assert_response :not_found
  end

  test "anonymous visitor is redirected and empty history is explicit" do
    get history_url
    assert_response :success
    assert_select "p", text: "Nenhuma alteração de recursos registrada nesta página."
    sign_out
    get history_url
    assert_redirected_to new_session_url
  end

  private

  def update_health(value)
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { health_points: value } }
  end

  def history_url
    campaign_character_sheet_history_url(@campaign, membership_id: @membership.id)
  end

  def entry_url(entry, id: entry.id)
    campaign_character_sheet_history_entry_url(@campaign, membership_id: @membership.id, id: id)
  end
end
