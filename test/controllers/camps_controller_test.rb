require "test_helper"
require_relative "../test_helpers/camp_test_helper"

class CampsControllerTest < ActionDispatch::IntegrationTest
  include CampTestHelper
  setup do
    prepare_camp
    sign_in_as(@player)
  end

  test "shared page does not create data on GET and player can edit only reserves and notes" do
    assert_no_difference("Camp.count") { get campaign_camp_url(@campaign) }
    assert_response :success
    assert_select "input[name=operation][value=resources]", count: 1
    assert_select "input[name=operation][value=notes]", count: 1
    assert_select "input[name=operation][value=base]", count: 0
    patch campaign_camp_url(@campaign), params: { operation: "resources", revision: current_camp.revision, camp: { water: "3", food: "2", morale: "6" } }
    assert_response :redirect
    assert_equal({ "water" => 3, "food" => 2 }, current_camp.resources)
    assert_nil current_camp.morale
    patch campaign_camp_url(@campaign), params: { operation: "base", revision: current_camp.revision, camp: { morale: 6 } }
    assert_response :not_found
    post campaign_camp_npcs_url(@campaign), params: { revision: current_camp.revision, camp_npc: { name: "Forged" } }
    assert_response :not_found
  end

  test "master edits base and NPCs while player sees read-only requests and collective history" do
    sign_in_as(@master)
    get campaign_camp_url(@campaign)
    assert_response :success
    assert_select "input[name=operation][value=base]", count: 1
    post campaign_camp_npcs_url(@campaign), params: { revision: current_camp.revision, camp_npc: { name: "Rita", health_current: 5, health_maximum: 8, satisfaction: "Bem" } }
    assert_response :redirect
    npc = current_camp.camp_npcs.last!
    post campaign_camp_npc_requests_url(@campaign, npc), params: { revision: current_camp.revision, camp_npc_request: { description: "Sementes" } }
    assert_response :redirect
    request = npc.camp_npc_requests.last!
    patch campaign_camp_npc_request_url(@campaign, npc, request), params: { revision: current_camp.revision, camp_npc_request: { status: "completed" } }
    assert request.reload.completed?
    get campaign_camp_url(@campaign)
    assert_response :success
    assert_select "select[name='camp_npc_request[status]']", count: 1
    sign_in_as(@player)
    get campaign_camp_url(@campaign)
    assert_response :success
    assert_select "li", text: /Sementes — Concluída/
    assert_select "select[name='camp_npc_request[status]']", count: 0
    patch campaign_camp_npc_request_url(@campaign, npc, request), params: { revision: current_camp.revision, camp_npc_request: { status: "cancelled" } }
    assert_response :not_found
    get history_campaign_camp_url(@campaign)
    assert_response :success
    assert_select "article", count: 3
    assert_select "summary", text: "Consultar estado anterior", count: 3
  end

  test "campaign boundaries protect shared page NPCs requests and history" do
    camp_change("npc_create", name: "Rita")
    npc = current_camp.camp_npcs.last!
    camp_change("request_create", npc_id: npc.id, description: "Sementes")
    request = npc.camp_npc_requests.last!
    get campaign_camp_url(campaigns(:two))
    assert_response :not_found
    get history_campaign_camp_url(campaigns(:two))
    assert_response :not_found
    sign_in_as(@master)
    other = campaigns(:two)
    other.in_progress!
    other.campaign_memberships.find_by!(user: @master).master!
    other_camp = other.create_camp!
    patch campaign_camp_npc_url(other, npc), params: { revision: other_camp.revision, camp_npc: { name: "Invadido" } }
    assert_response :not_found
    patch campaign_camp_npc_request_url(other, npc, request), params: { revision: other_camp.revision, camp_npc_request: { status: "cancelled" } }
    assert_response :not_found
    assert_equal "Rita", npc.reload.name
    assert request.reload.open?
  end

  test "stale forms and invalid health fail safely and finished campaigns remain readable" do
    revision = current_camp.revision
    camp_change("notes", actor: @player, notes: "Novo registro")
    patch campaign_camp_url(@campaign), params: { operation: "resources", revision: revision, camp: { water: "5" } }
    assert_response :redirect
    assert_equal Camp::RESOURCE_LABELS.keys.index_with { 0 }, current_camp.resources
    sign_in_as(@master)
    post campaign_camp_npcs_url(@campaign), params: { revision: current_camp.revision, camp_npc: { name: "Rita", health_current: 9, health_maximum: 8 } }
    assert_response :redirect
    assert_empty current_camp.camp_npcs
    @campaign.finished!
    get campaign_camp_url(@campaign)
    assert_response :success
    assert_select ".camp-workspace form", count: 0
    assert_no_difference("CampHistoryEntry.count") do
      patch campaign_camp_url(@campaign), params: { operation: "notes", revision: current_camp.revision, camp: { notes: "forged" } }
    end
    assert_equal "Novo registro", current_camp.notes
  end
  test "inline resources and notes save JSON with a fresh revision" do
    get campaign_camp_url(@campaign)
    assert_select ".camp-reserve input[type=number]", count: 12
    assert_select ".camp-reserve input[value='0']", count: 12
    assert_select "#camp-inline-notes", count: 1
    assert_select "details summary", text: "Ajustar reservas de recursos", count: 0
    revision = current_camp.revision
    patch campaign_camp_url(@campaign), params: { operation: "resources", revision: revision, camp: { water: "2", food: "1" } }, as: :json
    assert_response :success
    payload = response.parsed_body
    assert_equal 3, payload["total"]
    assert_equal current_camp.revision, payload["revision"]
    patch campaign_camp_url(@campaign), params: { operation: "notes", revision: payload["revision"], camp: { notes: "Planejar a coleta" } }, as: :json
    assert_response :success
    assert_equal "Planejar a coleta", current_camp.notes
    patch campaign_camp_url(@campaign), params: { operation: "notes", revision: revision, camp: { notes: "Antigo" } }, as: :json
    assert_response :unprocessable_entity
    assert_equal "Planejar a coleta", current_camp.notes
  end
  test "camp lists players with their current health condition" do
    sheet = @player.character_sheets.find_by!(campaign_membership: @campaign.campaign_memberships.find_by!(user: @player))
    sheet.update_columns(name: "Lia", creation_completed: true, health_points: 0)
    get campaign_camp_url(@campaign)
    assert_response :success
    assert_select ".camp-player-record h4", text: "Lia"
    assert_select ".camp-player-record .camp-inhabitant-condition", text: /Morto/
    sheet.update_columns(health_points: nil)
    get campaign_camp_url(@campaign)
    assert_select ".camp-player-record .camp-inhabitant-condition", text: /Saúde não informada/
    assert_select ".camp-player-record .camp-inhabitant-condition", text: /Morto/, count: 0
    sheet.update_columns(creation_completed: false)
    get campaign_camp_url(@campaign)
    assert_select ".camp-player-record .camp-inhabitant-condition", text: /Ficha em criação/
  end

  test "management dialogs and edit buttons are only rendered for the master" do
    get campaign_camp_url(@campaign)
    assert_response :success
    assert_select ".camp-toolbar", count: 0
    assert_select "dialog.camp-dialog", count: 0
    assert_select "[data-camp-dialog-open]", count: 0

    sign_in_as(@master)
    post campaign_camp_npcs_url(@campaign), params: { revision: current_camp.revision, camp_npc: { name: "Rita", health_current: 6, health_maximum: 8 } }
    npc = current_camp.camp_npcs.first
    get campaign_camp_url(@campaign)
    assert_select ".camp-toolbar [data-camp-dialog-open=camp-dialog-base]"
    assert_select ".camp-toolbar [data-camp-dialog-open=camp-dialog-new-npc]", text: "Adicionar habitante"
    assert_select ".camp-npc-record [data-camp-dialog-open=?]", "camp-dialog-npc-#{npc.id}"
    assert_select "dialog#camp-dialog-npc-#{npc.id} form", minimum: 2
    assert_select "dialog#camp-dialog-new-npc form[action=?]", campaign_camp_npcs_path(@campaign)
    assert_select "dialog#camp-dialog-base input[name=operation][value=base]"
    assert_select "main form, .camp-workspace > form", count: 0
  end
end
