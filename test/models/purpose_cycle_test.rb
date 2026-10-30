require "test_helper"
require_relative "../test_helpers/purpose_cycle_test_helper"

class PurposeCycleTest < ActiveSupport::TestCase
  include PurposeCycleTestHelper
  setup { prepare_purpose_cycle }

  test "fulfillment preserves original records and opening a cycle does not replace unfinished purposes" do
    assert @legacy.active?
    assert_equal 2, @member.current_collective_purposes.size
    token = SecureRandom.uuid
    fulfill_and_start(token: token)
    assert @legacy.reload.fulfilled?
    assert_equal @master.user, @legacy.fulfilled_by
    assert_equal @cycle, @legacy.renewed_in_cycle
    assert_equal 2, @cycle.number
    assert_equal 3, @cycle.participants.count
    assert_equal [ @other_legacy.reference ], @member.current_collective_purposes.map(&:reference)
    assert_equal 1, @member.reload.collective_purpose_proposals.count
    assert @member.collective_purpose_selection.confirmed_at
    assert_equal @cycle, ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: token)
    assert_equal 1, @campaign.purpose_cycles.count
  end

  test "all participants propose and every confirmed player adds own and other purpose immediately" do
    fulfill_and_start
    propose_all
    assert @cycle.choosing?
    choose_for(@member, @other)
    assert_equal 3, @member.reload.current_collective_purposes.size
    assert_equal 1, @other.reload.current_collective_purposes.size
    assert cycle_participant(@other).active?
    assert_not cycle_participant(@member).active?
    choose_for(@other, @member)
    assert @cycle.reload.completed?
    assert_equal 3, @other.reload.current_collective_purposes.size
    assert cycle_participant(@member).active?
    assert_equal "Ponte antiga", @member.current_collective_purposes.first.description
  end

  test "missing proposals own choices cross-cycle targets and modifying submitted choices are blocked" do
    fulfill_and_start
    assert_raises(ManagePurposeCycles::Error) { choose_for(@member, @other) }
    propose_all
    assert_raises(ManagePurposeCycles::Error) { choose_for(@member, @member) }
    assert_raises(ActiveRecord::RecordNotFound) do
      ManagePurposeCycles.change(cycle: @cycle, actor: @member.user, operation: "choose", attributes: { proposal_id: -1 })
    end
    assert_raises(ActiveRecord::RecordNotFound) { choose_for(@master, @member) }
    assert_raises(ManagePurposeCycles::Error) do
      ManagePurposeCycles.change(cycle: @cycle, actor: @member.user, operation: "propose", attributes: { description: "Alterado" })
    end
    choose_for(@member, @other)
    assert_raises(ManagePurposeCycles::Error) { choose_for(@member, @master) }
  end

  test "inactive own purpose can be replaced only once after all confirmations" do
    fulfill_and_start
    propose_all
    choose_for(@member, @master)
    assert_not cycle_participant(@member).can_replace_own_purpose?
    choose_for(@other, @master)
    assert cycle_participant(@member).can_replace_own_purpose?
    ManagePurposeCycles.change(cycle: @cycle, actor: @member.user, operation: "replace", attributes: { proposal_id: cycle_participant(@other).id })
    assert_equal cycle_participant(@other).id, cycle_participant(@member).replacement_participant_id
    assert cycle_participant(@other).active?
    assert_not cycle_participant(@member).can_replace_own_purpose?
    assert_equal [ @other_legacy.reference, cycle_participant(@other).reference, cycle_participant(@master).reference ], @member.reload.current_collective_purposes.map(&:reference)
  end

  test "new cycle requires new fulfillment and completed previous choices" do
    assert_raises(ManagePurposeCycles::Error) { ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: SecureRandom.uuid) }
    fulfill_and_start
    ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @other_legacy.reference)
    assert_raises(ManagePurposeCycles::Error) { ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: SecureRandom.uuid) }
    propose_all
    choose_for(@member, @other)
    choose_for(@other, @member)
    next_cycle = ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: SecureRandom.uuid)
    assert_equal 3, next_cycle.number
    assert_equal 2, @member.reload.current_collective_purposes.size
    assert_equal next_cycle, @other_legacy.reload.renewed_in_cycle
  end

  test "individual restoration keeps current cycles and fulfilled collective purposes" do
    UpdateCharacterSheetResources.call(sheet: @sheet, actor: @member.user, attributes: { health_points: @sheet.health_points - 1 })
    entry = @sheet.history_entries.last!
    fulfill_and_start
    propose_all
    choose_for(@member, @other)
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, actor: @member.user, entry: entry)
    token = request.review_token(CharacterSheetSnapshot.capture(@sheet))
    assert_equal :reviewed, ReviewCharacterSheetRestoration.call(request: request, actor: @master.user, decision: "approve", token: token)
    assert @legacy.reload.fulfilled?
    assert_equal 3, @member.reload.current_collective_purposes.size
    assert cycle_participant(@member).confirmed_at
    historical = CharacterSheetSnapshot.new(entry.before_snapshot)
    assert_equal [ "Abrigo antigo", "Ponte antiga" ], historical.collective_purposes.map(&:description)
  end

  test "history failure rolls back completion new cycles and proposal submission" do
    callback = -> { raise "history unavailable" }
    PurposeActivityEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @legacy.reference) }
    assert_not @legacy.reload.fulfilled?
    PurposeActivityEntry.skip_callback(:create, :before, callback)
    callback = nil
    ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @legacy.reference)
    callback = -> { raise "history unavailable" }
    PurposeActivityEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: SecureRandom.uuid) }
    assert_equal 0, @campaign.purpose_cycles.count
    assert_nil @legacy.reload.renewed_in_cycle_id
    PurposeActivityEntry.skip_callback(:create, :before, callback)
    callback = nil
    @cycle = ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: SecureRandom.uuid)
    callback = -> { raise "history unavailable" }
    PurposeActivityEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) do
      ManagePurposeCycles.change(cycle: @cycle, actor: @member.user, operation: "propose", attributes: { description: "Não deve salvar" })
    end
    assert_nil cycle_participant(@member).submitted_at
    assert_equal "", cycle_participant(@member).description
  ensure
    PurposeActivityEntry.skip_callback(:create, :before, callback) if callback
  end

  test "master only fulfillment idempotency and closed campaign guards" do
    assert_raises(ActiveRecord::RecordNotFound) { ManagePurposeCycles.fulfill(campaign: @campaign, actor: @member.user, reference: @legacy.reference) }
    assert_raises(ActiveRecord::RecordNotFound) { ManagePurposeCycles.start(campaign: @campaign, actor: @member.user, token: SecureRandom.uuid) }
    fulfill_and_start
    assert_no_difference("PurposeActivityEntry.count") do
      ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @legacy.reference)
    end
    @campaign.finished!
    assert_raises(ManagePurposeCycles::Error) { propose_all }
    assert_raises(ManagePurposeCycles::Error) { ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @other_legacy.reference) }
  end
  test "late arrival preserves initial readiness and joins only cycles opened after completion" do
    assert @campaign.all_players_ready?
    user = User.create!(email_address: "late-purpose@example.com", password: "password")
    late = @campaign.campaign_memberships.create!(user: user, role: :player, joined_after_start: true)
    assert @campaign.reload.all_players_ready?
    assert @campaign.collective_proposals_ready?
    fulfill_and_start
    assert_not @cycle.participants.exists?(campaign_membership: late)
    late.create_late_arrival_setup!(updated_by: @master.user, confirmed_by: @master.user, confirmed_at: Time.current)
    attrs = @sheet.attributes.except("id", "campaign_membership_id", "created_at", "updated_at")
    sheet = late.create_character_sheet!(attrs.merge("personal_purposes_attributes" => [ { description: "Abrigo" }, { description: "Família" } ]))
    assert sheet.creation_completed?
    assert_not @cycle.participants.exists?(campaign_membership: late)
    assert_empty late.current_collective_purposes
    propose_all
    choose_for(@member, @other)
    choose_for(@other, @member)
    ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @other_legacy.reference)
    next_cycle = ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: SecureRandom.uuid)
    assert next_cycle.participants.exists?(campaign_membership: late)
    assert @campaign.reload.all_players_ready?
  end
end
