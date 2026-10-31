require "test_helper"
require_relative "../test_helpers/camp_test_helper"

class CampTest < ActiveSupport::TestCase
  include CampTestHelper
  setup { prepare_camp }

  test "history identifies increases decreases and previously unknown values" do
    entry = CampHistoryEntry.new(before_state: { "resources" => { "water" => 5, "wood" => 1 }, "base" => { "defense" => nil } },
      after_state: { "resources" => { "water" => 2, "wood" => 4 }, "base" => { "defense" => 2 } })
    assert_includes entry.change_lines, { text: "−3 Água · 5 → 2", direction: "decrease" }
    assert_includes entry.change_lines, { text: "+3 Madeira · 1 → 4", direction: "increase" }
    assert_includes entry.change_lines, { text: "Defesa: Não informado → 2", direction: "neutral" }
  end

  test "one shared camp records unknown values without invented base statistics" do
    assert_nil current_camp.population
    assert_equal Camp::RESOURCE_LABELS.keys.index_with { 0 }, current_camp.resources
    assert_equal 0, Camp.where(campaign: @campaign).count
    camp_change("notes", actor: @player, notes: "Rio perto da base")
    camp_change("base", name: "Abrigo", population: "2", population_capacity: "4", reserves_capacity: "5",
      mobility: "1", defense: "2", morale: "3", belligerence: "0")
    camp_change("resources", actor: @player, water: "2", food: "3", medicine: "0")
    assert_equal 1, Camp.where(campaign: @campaign).count
    camp = current_camp
    assert_equal 5, camp.reserves_total
    assert_equal "Rio perto da base", camp.notes
    assert_equal 0, camp.resources["medicine"]
    assert_equal 2, camp.population
    assert_equal 3, camp.history_entries.count
    entry = camp.history_entries.last
    assert_equal @player, entry.actor
    assert_equal Camp::RESOURCE_LABELS.keys.index_with { 0 }, entry.before_state.fetch("resources")
    assert_equal({ "water" => 2, "food" => 3, "medicine" => 0 }, entry.after_state.fetch("resources"))
  end

  test "players cannot change base NPCs or requests or inject base fields through resources" do
    %w[base npc_create npc_update request_create request_update].each do |operation|
      assert_raises(ActiveRecord::RecordNotFound) { camp_change(operation, actor: @player, name: "forged") }
    end
    camp_change("resources", actor: @player, water: "2", morale: "6", name: "forged")
    assert_nil current_camp.morale
    assert_equal "Acampamento", current_camp.name
  end

  test "invalid resources attributes and stale forms never partially save" do
    camp_change("resources", actor: @player, water: "2")
    revision = current_camp.revision
    camp_change("notes", actor: @player, notes: "Mudou")
    assert_no_difference("CampHistoryEntry.count") do
      assert_raises(ManageCamp::Error) do
        ManageCamp.call(campaign: @campaign, actor: @player, operation: "resources", revision: revision, attributes: { food: "8" })
      end
      [ "-1", "1.5", "oops" ].each do |value|
        assert_raises(ActiveRecord::RecordInvalid) { camp_change("resources", actor: @player, water: value) }
      end
      assert_raises(ActiveRecord::RecordInvalid) { camp_change("base", defense: 7) }
      assert_raises(ActiveRecord::RecordInvalid) { camp_change("base", population: -1) }
    end
    assert_equal({ "water" => 2 }, current_camp.resources)
    camp_change("notes", actor: @player, notes: "Mudou")
    assert_equal 2, current_camp.history_entries.count
  end

  test "population and reserves above capacity stay recorded for physical resolution" do
    camp_change("base", population: 3, population_capacity: 2, reserves_capacity: 1)
    camp_change("resources", actor: @player, water: "2", food: "3")
    assert_equal 3, current_camp.population
    assert_equal 5, current_camp.reserves_total
  end

  test "master manages NPC health satisfaction and request lifecycle with full history" do
    camp_change("npc_create", name: "Rita", health_current: "6", health_maximum: "8", satisfaction: "Preocupada", notes: "Cuida da horta")
    npc = current_camp.camp_npcs.last!
    camp_change("request_create", npc_id: npc.id, description: "Buscar sementes", status: "completed")
    request = npc.camp_npc_requests.last!
    assert request.open?
    camp_change("request_update", npc_id: npc.id, request_id: request.id, status: "completed")
    assert request.reload.completed?
    camp_change("request_update", npc_id: npc.id, request_id: request.id, status: "cancelled")
    assert request.reload.cancelled?
    camp_change("npc_update", npc_id: npc.id, health_current: "4", satisfaction: "Aliviada")
    assert_equal 4, npc.reload.health_current
    assert_equal "Aliviada", npc.satisfaction
    entry = current_camp.history_entries.last
    assert_equal 6, entry.before_state.fetch("npcs").first.fetch("health_current")
    assert_equal 4, entry.after_state.fetch("npcs").first.fetch("health_current")
    assert_equal 5, current_camp.history_entries.count
    assert_raises(ActiveRecord::RecordInvalid) { camp_change("npc_update", npc_id: npc.id, health_current: 9) }
    assert_raises(ActiveRecord::RecordInvalid) { camp_change("request_update", npc_id: npc.id, request_id: request.id, status: "invalid") }
    assert_equal 4, npc.reload.health_current
  end

  test "history failure rolls back shared resources and NPC creation" do
    callback = -> { raise "history unavailable" }
    CampHistoryEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { camp_change("resources", actor: @player, water: "2") }
    assert_nil @campaign.reload.camp
    assert_raises(RuntimeError) { camp_change("npc_create", name: "Rita") }
    assert_nil @campaign.reload.camp
    assert_equal 0, CampNpc.count
  ensure
    CampHistoryEntry.skip_callback(:create, :before, callback) if callback
  end

  test "finished campaign and outsiders cannot mutate collective data" do
    outsider = User.create!(email_address: "camp-outsider@example.com", password: "password")
    assert_raises(ActiveRecord::RecordNotFound) { camp_change("notes", actor: outsider, notes: "forged") }
    @campaign.finished!
    assert_raises(ManageCamp::Error) { camp_change("notes", actor: @player, notes: "forged") }
    assert_nil @campaign.reload.camp
  end
end
