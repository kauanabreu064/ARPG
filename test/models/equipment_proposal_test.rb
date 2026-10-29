require "test_helper"
require_relative "../test_helpers/equipment_proposal_test_helper"

class EquipmentProposalTest < ActiveSupport::TestCase
  include EquipmentProposalTestHelper
  setup { prepare_shop }

  test "pending proposal grants nothing and approval atomically adds template and one frozen copy" do
    proposal = propose
    initial = @sheet.current_inventory
    assert proposal.pending?
    assert_nil @sheet.reload.inventory_items
    assert_not InventoryCatalog.entries(campaign: @campaign).key?("custom:#{proposal.id}")
    assert_equal :reviewed, proposal.review_by(actor: @master.user, decision: "approve", comment: "Pode usar.")
    assert proposal.reload.approved?
    assert_equal @master.user, proposal.reviewed_by
    assert_equal "Pode usar.", proposal.review_comment
    assert_equal initial.size + 1, @sheet.reload.current_inventory.size
    item = @sheet.current_inventory.last
    assert_equal 1, item["quantity"]
    assert_equal 4, item["quality"]
    assert_equal proposal.effects, item["effects"]
    assert_equal proposal.description, item["description"]
    assert_equal proposal.id, item["proposal_id"]
    assert_equal proposal.name, InventoryCatalog.search(query: "LANCA", kind: "artifact", campaign: @campaign).fetch("custom:#{proposal.id}")["name"]
    entry = @sheet.history_entries.last
    assert_equal @master.user, entry.actor
    assert_equal initial, entry.before_snapshot.dig("presentation", "inventory")
    assert_equal :already_reviewed, proposal.review_by(actor: @master.user, decision: "approve")
    assert_equal initial.size + 1, @sheet.reload.current_inventory.size
    assert_equal 1, @sheet.history_entries.count
  end

  test "rejection is recorded without inventory or catalog changes" do
    proposal = propose
    assert_equal :reviewed, proposal.review_by(actor: @master.user, decision: "reject", comment: "Rever alcance.")
    assert proposal.reload.rejected?
    assert_nil @sheet.reload.inventory_items
    assert_equal 0, @sheet.history_entries.count
    assert_equal :already_reviewed, proposal.review_by(actor: @master.user, decision: "approve")
    assert_not InventoryCatalog.entries(campaign: @campaign).key?("custom:#{proposal.id}")
  end

  test "a new proposal keeps old approval and existing copies immutable" do
    original = propose
    original.review_by(actor: @master.user, decision: "approve")
    old_item = @sheet.reload.current_inventory.last.deep_dup
    revision = EquipmentProposal.submit(sheet: @sheet, actor: @member.user, revision_of: original,
      attributes: proposal_attributes.merge(name: "Lança revisada", effects: "Outro efeito."))
    assert_equal original.id, revision.revision_of_id
    assert revision.pending?
    assert_equal old_item, @sheet.reload.current_inventory.last
    revision.review_by(actor: @master.user, decision: "approve")
    assert_equal old_item, @sheet.reload.current_inventory[-2]
    assert_equal "Outro efeito.", @sheet.current_inventory.last["effects"]
    assert InventoryCatalog.entries(campaign: @campaign).key?("custom:#{original.id}")
    assert InventoryCatalog.entries(campaign: @campaign).key?("custom:#{revision.id}")
    assert_raises(ActiveRecord::ReadonlyAttributeError) { original.update!(name: "Alterado") }
  end

  test "idempotent submission protects a resent form and rejects changed intent" do
    attributes = proposal_attributes
    first = EquipmentProposal.submit(sheet: @sheet, actor: @member.user, attributes: attributes)
    assert_no_difference("EquipmentProposal.count") do
      assert_equal first, EquipmentProposal.submit(sheet: @sheet, actor: @member.user, attributes: attributes)
    end
    assert_raises(EquipmentProposal::Error) do
      EquipmentProposal.submit(sheet: @sheet, actor: @member.user, attributes: attributes.merge(name: "Outro"))
    end
  end

  test "validations and role restrictions prevent unauthorized or incomplete proposals" do
    assert_raises(ActiveRecord::RecordInvalid) { propose(effects: "") }
    assert propose(kind: "common", effects: "").persisted?
    [ { quality: 7 }, { scarcity: -1 }, { scarcity: "1.5" }, { kind: "invented" }, { name: "" }, { description: "" }, { effects: "x" * 4001 } ].each do |overrides|
      assert_raises(ActiveRecord::RecordInvalid) { propose(**overrides) }
    end
    assert_raises(EquipmentProposal::Error) do
      EquipmentProposal.submit(sheet: @sheet, actor: @master.user, attributes: proposal_attributes)
    end
    proposal = propose
    assert_raises(ActiveRecord::RecordNotFound) { proposal.review_by(actor: @member.user, decision: "approve") }
    assert_raises(EquipmentProposal::Error) { proposal.review_by(actor: @master.user, decision: "invented") }
    @campaign.finished!
    assert_raises(EquipmentProposal::Error) { propose }
    assert_raises(EquipmentProposal::Error) { proposal.review_by(actor: @master.user, decision: "approve") }
  end

  test "approved templates can be added again but cannot cross campaign boundaries" do
    proposal = propose
    proposal.review_by(actor: @master.user, decision: "approve")
    ManageCharacterInventory.call(sheet: @sheet.reload, actor: @member.user, action: "add", attributes: {
      revision: @sheet.inventory_revision, catalog_key: "custom:#{proposal.id}", quantity: "2"
    })
    assert_equal 2, @sheet.reload.current_inventory.last["quantity"]
    assert_equal proposal.effects, @sheet.current_inventory.last["effects"]
    other = character_sheets(:two)
    other.campaign_membership.campaign.in_progress!
    other.update!(@sheet.attributes.except("id", "campaign_membership_id", "created_at", "updated_at", "inventory_items").merge(
      personal_purposes_attributes: [ { description: "Abrigo" } ]))
    assert_not InventoryCatalog.entries(campaign: other.campaign_membership.campaign).key?("custom:#{proposal.id}")
    assert_raises(ManageCharacterInventory::Error) do
      ManageCharacterInventory.call(sheet: other, actor: other.campaign_membership.user, action: "add", attributes: {
        revision: other.inventory_revision, catalog_key: "custom:#{proposal.id}", quantity: "1"
      })
    end
    assert_raises(EquipmentProposal::Error) do
      EquipmentProposal.submit(sheet: other.reload, actor: other.campaign_membership.user, revision_of: proposal, attributes: proposal_attributes)
    end
  end

  test "history failure rolls back approval item and catalog visibility" do
    proposal = propose
    callback = -> { raise "history unavailable" }
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { proposal.review_by(actor: @master.user, decision: "approve") }
    assert proposal.reload.pending?
    assert_nil proposal.reviewed_by
    assert_nil @sheet.reload.inventory_items
    assert_not InventoryCatalog.entries(campaign: @campaign).key?("custom:#{proposal.id}")
  ensure
    CharacterSheetHistoryEntry.skip_callback(:create, :before, callback) if callback
  end

  test "restoration removes the granted copy but preserves campaign approval without granting again" do
    proposal = propose
    proposal.review_by(actor: @master.user, decision: "approve")
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, actor: @member.user, entry: @sheet.history_entries.last)
    token = request.review_token(CharacterSheetSnapshot.capture(@sheet))
    assert_equal :reviewed, ReviewCharacterSheetRestoration.call(request: request, actor: @master.user, decision: "approve", token: token)
    assert_not @sheet.reload.current_inventory.any? { |item| item["proposal_id"] == proposal.id }
    assert InventoryCatalog.entries(campaign: @campaign).key?("custom:#{proposal.id}")
    assert_equal :already_reviewed, proposal.reload.review_by(actor: @master.user, decision: "approve")
    assert_not @sheet.reload.current_inventory.any? { |item| item["proposal_id"] == proposal.id }
  end
end
