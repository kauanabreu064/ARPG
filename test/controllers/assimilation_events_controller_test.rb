require "test_helper"
require_relative "../test_helpers/assimilation_test_helper"

class AssimilationEventsControllerTest < ActionDispatch::IntegrationTest
  include AssimilationTestHelper
  setup do
    prepare_shop
    sign_in_as(@master.user)
  end

  test "master starts initial event player records physical results and buys without approval" do
    get campaign_assimilation_events_url(@campaign)
    assert_response :success
    post campaign_assimilation_events_url(@campaign), params: { membership_id: @member.id, kind: "initial", request_token: SecureRandom.uuid }
    event = AssimilationEvent.last!
    assert_response :redirect
    sign_in_as(@member.user)
    get campaign_assimilation_events_url(@campaign)
    assert_response :success
    assert_select "a.assimilation-event-row[data-status=awaiting_roll]", count: 1
    assert_select "a.assimilation-event-row", text: /Continuar evento/
    assert_select "main form", count: 0
    get campaign_assimilation_event_url(@campaign, event)
    assert_response :success
    assert_select "strong", text: "1d10 + 1d12"
    patch campaign_assimilation_event_url(@campaign, event), params: { operation: "roll", revision: event.revision, assimilation: { A: 1, B: 0, C: 0 } }
    assert event.reload.awaiting_cards?
    patch campaign_assimilation_event_url(@campaign, event), params: { operation: "cards", revision: event.revision, assimilation: { F: "2" } }
    assert event.reload.shopping?
    post buy_campaign_assimilation_event_url(@campaign, event), params: { mutation_key: "2F:1", request_token: SecureRandom.uuid, cost: 0, bonuses: { reaction: 99 } }
    assert_equal 2, @sheet.reload.aptitude_value("reaction")
    assert_equal 1, event.reload.spent.fetch("A")
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "section#mutations h3", text: /Ligeiro/
    patch campaign_assimilation_event_url(@campaign, event), params: { operation: "complete", revision: event.revision, assimilation: { A: 0 } }
    assert event.reload.completed?
    sign_in_as(@master.user)
    get campaign_assimilation_event_url(@campaign, event)
    assert_select '.assimilation-acquired-mutations [data-mutation-gallery] .sheet-mutation-card[tabindex="0"]', count: 1
    assert_select ".mutation-wild-aura", count: 1
    assert_select "main form", count: 0
    get campaign_player_character_sheet_url(@campaign, membership_id: @member.id)
    assert_select '[data-mutation-gallery] .sheet-mutation-card[tabindex="0"]', count: 1
    assert_select ".mutation-wild-aura", count: 1
    sign_in_as(@member.user)
    get campaign_character_sheet_history_entry_url(@campaign, membership_id: @member.id, id: @sheet.history_entries.last.id)
    assert_response :success
    assert_select "section#mutations", count: 1
    assert_select "section#mutations form", count: 0
  end

  test "roles and campaign membership scope every event operation" do
    event = start_assimilation
    sign_in_as(@member.user)
    post campaign_assimilation_events_url(@campaign), params: { membership_id: @member.id, kind: "initial", request_token: SecureRandom.uuid }
    assert_response :not_found
    patch campaign_assimilation_event_url(@campaign, event), params: { operation: "cancel", revision: event.revision, assimilation: { A: 0 } }
    assert_response :not_found
    outsider = User.create!(email_address: "assimilation-other@example.com", password: "password")
    @campaign.campaign_memberships.create!(user: outsider, role: :player)
    sign_in_as(outsider)
    get campaign_assimilation_events_url(@campaign)
    assert_response :success
    assert_select "a.assimilation-event-row", count: 0
    get campaign_assimilation_event_url(@campaign, event)
    assert_response :not_found
    post buy_campaign_assimilation_event_url(@campaign, event), params: { mutation_key: "2F:1", request_token: SecureRandom.uuid }
    assert_response :not_found
    sign_in_as(@master.user)
    get campaign_assimilation_event_url(campaigns(:two), event)
    assert_response :not_found
    post buy_campaign_assimilation_event_url(@campaign, event), params: { mutation_key: "2F:1", request_token: SecureRandom.uuid }
    assert_response :not_found
  end

  test "stale results fail safely and pressure ten is an alert rather than a player lock" do
    @sheet.update!(assimilation_pressure: 9)
    event = start_assimilation
    revision = event.revision
    assimilation_change(event, "roll", A: 0, B: 0, C: 1)
    sign_in_as(@member.user)
    patch campaign_assimilation_event_url(@campaign, event), params: { operation: "roll", revision: revision, assimilation: { A: 0, B: 0, C: 0 } }
    assert_response :redirect
    assert_equal 10, @sheet.reload.assimilation_pressure
    get campaign_assimilation_event_url(@campaign, event)
    assert_response :success
    assert_select "p[role=alert]", text: /perda permanente/
    assimilation_change(event, "cards", H: "A")
    post buy_campaign_assimilation_event_url(@campaign, event), params: { mutation_key: "AH:1", request_token: SecureRandom.uuid }
    assert_equal 1, @sheet.acquired_mutations.active.count
    @campaign.finished!
    get campaign_assimilation_event_url(@campaign, event)
    assert_response :success
    assert_select "main form", count: 0
    assert_no_difference("AcquiredMutation.count") do
      post buy_campaign_assimilation_event_url(@campaign, event), params: { mutation_key: "AH:2", request_token: SecureRandom.uuid }
    end
  end
end
