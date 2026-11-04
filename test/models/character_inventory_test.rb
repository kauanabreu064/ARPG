require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class CharacterInventoryTest < ActiveSupport::TestCase
  include ShopTestHelper
  setup { prepare_shop }

  test "legacy package arrows are stacked without merging distinct notes or losing quantities" do
    first = InventoryCatalog.build(id: "package:2:1", name: "Flecha", origin: "Pacote Nômade", quantity: 3)
    second = first.merge("id" => "package:2:2", "quantity" => 4)
    special = first.merge("id" => "package:2:3", "notes" => "Ponta especial")
    @sheet.update!(inventory_items: [ first, second, special ])
    assert_equal [ 7, 3 ], @sheet.current_inventory.map { |item| item["quantity"] }
    assert_equal "package:2:1", @sheet.current_inventory.first["id"]
    assert_equal 3, @sheet.reload.inventory_items.size
    mutate("consume", item_id: first["id"], quantity: "2")
    assert_equal [ 5, 3 ], @sheet.reload.current_inventory.map { |item| item["quantity"] }
    assert_equal 2, @sheet.inventory_items.size
    assert_equal "Ponta especial", @sheet.current_inventory.last["notes"]
  end

  test "initial inventory is split without changing the original sheet or duplicating on writes" do
    items = @sheet.current_inventory
    assert_nil @sheet.inventory_items
    assert_equal 1, items.count { |item| item["name"] == "Flecha" }
    assert_equal 10, items.find { |item| item["name"] == "Flecha" }["quantity"]
    assert_equal 1, items.count { |item| item["name"] == "Aljava" }
    assert items.all? { |item| item["quality"] == 3 }
    mutate("add", catalog_key: "common:faca", quantity: "2")
    assert_equal items.size + 1, @sheet.reload.current_inventory.size
    mutate("add", catalog_key: "artifact:lanterna", quantity: "1")
    assert_equal items.size + 2, @sheet.reload.current_inventory.size
    assert_equal "nomade", @sheet.initial_equipment_package
    assert_equal 2, @sheet.history_entries.where(event_type: "inventory_update").count
    assert_equal items, @sheet.history_entries.first.before_snapshot.dig("presentation", "inventory")
  end

  test "player and master edit quantity quality and notes and history preserves old state" do
    item = @sheet.current_inventory.first
    mutate("update", item_id: item["id"], quantity: "4", quality: "0", notes: "Quebrou", actor: @master.user)
    assert_equal 4, @sheet.reload.current_inventory.first["quantity"]
    assert_equal 0, @sheet.current_inventory.first["quality"]
    entry = @sheet.history_entries.last
    assert_equal @master.user, entry.actor
    assert entry.change_lines.join.include?("Qualidade: 3 → 0")
    snapshot = CharacterSheetSnapshot.new(entry.before_snapshot)
    assert_equal 3, snapshot.current_inventory.first["quality"]
    mutate("remove", item_id: item["id"])
    assert_not @sheet.reload.current_inventory.any? { |entry| entry["id"] == item["id"] }
  end

  test "combatant offers two independent weapon choices and students have three books" do
    @sheet.update_columns(initial_equipment_package: "combatente")
    choices = @sheet.current_inventory.select { |item| item["weapon_choice"] }
    assert_equal 2, choices.size
    mutate("choose_weapon", item_id: choices.first["id"], weapon_key: "lanca")
    assert_equal 1, @sheet.reload.current_inventory.count { |item| item["weapon_choice"] }
    assert @sheet.current_inventory.any? { |item| item["name"] == "Lança" }
    assert_raises(ManageCharacterInventory::Error) { mutate("choose_weapon", item_id: choices.last["id"], weapon_key: "aviao") }
    @sheet.update_columns(initial_equipment_package: "estudioso", inventory_items: nil)
    assert_equal 3, @sheet.current_inventory.count { |item| item["name"] == "Livro" }
  end

  test "invalid input stale form and unavailable campaign do not change inventory or history" do
    revision = @sheet.inventory_revision
    mutate("add", catalog_key: "common:faca", quantity: "1")
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      assert_raises(ManageCharacterInventory::Error) do
        ManageCharacterInventory.call(sheet: @sheet, actor: @member.user, action: "add",
          attributes: { revision: revision, catalog_key: "common:faca", quantity: "1" })
      end
      %w[0 -1 1.5 abc].each do |quantity|
        assert_raises(ActiveRecord::RecordInvalid) { mutate("add", catalog_key: "common:faca", quantity: quantity) }
      end
      assert_raises(ManageCharacterInventory::Error) { mutate("add", catalog_key: "invented", quantity: "1") }
      item = @sheet.reload.current_inventory.first
      assert_raises(ActiveRecord::RecordInvalid) { mutate("update", item_id: item["id"], quantity: "1", quality: "7") }
      @campaign.finished!
      assert_raises(ManageCharacterInventory::Error) { mutate("remove", item_id: item["id"]) }
    end
  end

  test "foreign actors cannot mutate and history failure rolls back the entire edit" do
    outsider = User.create!(email_address: "inventory-outsider@example.com", password: "password")
    assert_raises(ManageCharacterInventory::Error) { mutate("add", catalog_key: "common:faca", quantity: "1", actor: outsider) }
    callback = -> { raise "history unavailable" }
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { mutate("add", catalog_key: "common:faca", quantity: "1") }
    assert_nil @sheet.reload.inventory_items
  ensure
    CharacterSheetHistoryEntry.skip_callback(:create, :before, callback) if callback
  end

  test "restoring inventory mutation returns initial items and handles legacy snapshots" do
    initial = @sheet.current_inventory
    mutate("add", catalog_key: "common:faca", quantity: "1")
    entry = @sheet.history_entries.last
    legacy = entry.before_snapshot.deep_dup
    legacy["attributes"].delete("inventory_items")
    legacy["presentation"].delete("inventory")
    entry.update!(before_snapshot: legacy)
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, actor: @member.user, entry: entry)
    token = request.review_token(CharacterSheetSnapshot.capture(@sheet.reload))
    assert_equal :reviewed, ReviewCharacterSheetRestoration.call(request: request, actor: @master.user, decision: "approve", token: token)
    assert_nil @sheet.reload.inventory_items
    assert_equal initial, @sheet.current_inventory
  end

  private

  def mutate(action, actor: @member.user, **attributes)
    @sheet.reload
    ManageCharacterInventory.call(sheet: @sheet, actor: actor, action: action,
      attributes: attributes.merge(revision: @sheet.inventory_revision))
  end
end
