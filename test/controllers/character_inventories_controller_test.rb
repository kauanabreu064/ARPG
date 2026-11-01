require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CharacterInventoriesControllerTest < ActionDispatch::IntegrationTest
  include ShopTestHelper
  setup do
    prepare_shop
    sign_in_as(@member.user)
  end

  test "master catalog search ignores accents and filters common equipment and artifacts" do
    sign_in_as(@master.user)
    get campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { q: "FACAO", kind: "common" }
    assert_response :success
    assert_select "select[name='inventory[catalog_key]'] option", count: 1
    assert_select "select[name='inventory[catalog_key]'] option[value='common:facao']"
    get campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { q: "faca", kind: "artifact" }
    assert_select "select[name='inventory[catalog_key]'] option[value='artifact:faca_combate']"
    assert_select "select[name='inventory[catalog_key]'] option[value='common:faca']", count: 0
    get campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { q: "nonexistent-item" }
    assert_select "select[name='inventory[catalog_key]']", count: 0
    assert_select "p", text: "Nenhum equipamento encontrado. Ajuste os filtros."
  end

  test "player sees initial items and edits own inventory with history" do
    get campaign_character_inventory_url(@campaign, membership_id: @member.id)
    assert_redirected_to campaign_character_sheet_url(@campaign, anchor: "inventory-state")
    follow_redirect!
    assert_select "#inventory-state h3", text: "Flecha", count: 10
    patch campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { operation: "add",
      inventory: { revision: @sheet.inventory_revision, catalog_key: "common:faca", quantity: "2", quality: "6", name: "forged" } }
    assert_response :redirect
    added = @sheet.reload.current_inventory.last
    assert_equal "Faca", added["name"]
    assert_equal 3, added["quality"]
    get campaign_character_sheet_history_entry_url(@campaign, membership_id: @member.id, id: @sheet.history_entries.last.id)
    assert_response :success
    assert_select "section#inventory-state", count: 1
    assert_select "section#inventory-state form", count: 0
  end

  test "master manages own campaign inventory and other players cannot access it" do
    sign_in_as(@master.user)
    get campaign_character_inventory_url(@campaign, membership_id: @member.id)
    assert_response :success
    patch campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { operation: "remove",
      inventory: { revision: @sheet.inventory_revision, item_id: @sheet.current_inventory.first["id"] } }
    assert_response :redirect
    assert_equal @master.user, @sheet.history_entries.last.actor
    outsider = User.create!(email_address: "other-inventory@example.com", password: "password")
    @campaign.campaign_memberships.create!(user: outsider, role: :player)
    sign_in_as(outsider)
    get campaign_character_inventory_url(@campaign, membership_id: @member.id)
    assert_response :not_found
    patch campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { operation: "remove", inventory: { revision: "x", item_id: "x" } }
    assert_response :not_found
  end

  test "finished campaign reads inventory but cannot edit and combatant has weapon options" do
    @sheet.update_columns(initial_equipment_package: "combatente")
    get campaign_character_inventory_url(@campaign, membership_id: @member.id)
    assert_redirected_to campaign_character_sheet_url(@campaign, anchor: "inventory-state")
    follow_redirect!
    assert_select "select[name='inventory[weapon_key]']", count: 2
    assert_select "option[value=lanca]", count: 2
    @campaign.finished!
    get campaign_character_inventory_url(@campaign, membership_id: @member.id)
    assert_redirected_to campaign_character_sheet_url(@campaign, anchor: "inventory-state")
    follow_redirect!
    assert_response :success
    assert_select "form", count: 0
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      patch campaign_character_inventory_url(@campaign, membership_id: @member.id), params: { operation: "add",
        inventory: { revision: @sheet.inventory_revision, catalog_key: "common:faca", quantity: "1" } }
    end
    assert_nil @sheet.reload.inventory_items
  end
  test "inline item consumption decrements quantity and removes the final unit with history" do
    path = campaign_character_inventory_url(@campaign, membership_id: @member.id)
    patch path, params: { operation: "add", inventory: { revision: @sheet.inventory_revision, catalog_key: "common:faca", quantity: "2" } }, as: :json
    assert_response :success
    item = @sheet.reload.current_inventory.last
    assert_difference("CharacterSheetHistoryEntry.count", 1) do
      patch path, params: { operation: "consume", inventory: { revision: @sheet.inventory_revision, item_id: item["id"], quantity: "1" } }, as: :json
    end
    assert_response :success
    assert_equal 1, @sheet.reload.current_inventory.find { |entry| entry["id"] == item["id"] }["quantity"]
    revision = @sheet.inventory_revision
    patch path, params: { operation: "consume", inventory: { revision: revision, item_id: item["id"], quantity: "2" } }, as: :json
    assert_response :unprocessable_entity
    assert_equal revision, @sheet.reload.inventory_revision
    patch path, params: { operation: "consume", inventory: { revision: revision, item_id: item["id"], quantity: "1" } }, as: :json
    assert_response :success
    assert_nil @sheet.reload.current_inventory.find { |entry| entry["id"] == item["id"] }
    patch path, params: { operation: "add", inventory: { revision: revision, catalog_key: "common:faca", quantity: "1" } }, as: :json
    assert_response :unprocessable_entity
  end
end
