require "test_helper"
require_relative "../test_helpers/assimilation_test_helper"

class AssimilationTest < ActiveSupport::TestCase
  include AssimilationTestHelper
  setup { prepare_shop }

  # A extração do livro grudou palavras ("RecebeumpontoemSagacidade", "incluaReação,você").
  test "catalog descriptions keep spaces between words" do
    glued = AssimilationCatalog::MUTATIONS.values.filter_map do |mutation|
      text = mutation.fetch("description")
      mutation.fetch("key") if text.match?(/[[:lower:]]{2}[[:upper:]][[:lower:]]|[[:lower:]][,.;][[:alpha:]]|[[:alpha:]]{19,}/)
    end
    assert_empty glued
  end

  # Os ícones do livro viraram letras soltas na extração: e (Ponto de Assimilação), d (Ponto de Determinação),
  # s (ponto de Saúde) e S (nível de Saúde). A, B e C continuam como símbolos dos dados.
  test "catalog descriptions spell out resource points instead of stray glyph letters" do
    stray = AssimilationCatalog::MUTATIONS.values.filter_map do |mutation|
      text = mutation.fetch("description")
      mutation.fetch("key") if text.match?(/(?<![\p{L}\d(])[dsS](?![\p{L}\d)´’])|(?<!\p{L})(?:um|dois|cada|todos os|gasta|gaste)\s+e(?=[\s,.;])/)
    end
    assert_empty stray
  end

  test "catalog has 52 cards 273 distinct mutations exact symbol costs and prerequisites" do
    assert_equal 52, AssimilationCatalog::CARDS.size
    assert_equal 273, AssimilationCatalog::MUTATIONS.size
    AssimilationCatalog::CARDS.each do |key, card|
      assert_equal key.end_with?("I") ? 3 : 6, card.fetch("mutations").size
      card.fetch("mutations").each do |mutation|
        assert mutation.fetch("description").present?
        assert mutation.fetch("cost").values.sum.positive?
        assert mutation.fetch("cost").values.all? { |value| value.is_a?(Integer) && value >= 0 }
      end
    end
    assert_equal 3, AssimilationCatalog::MUTATIONS.fetch("3G:4").fetch("minimum_level")
    assert_equal({ "perception" => 1 }, AssimilationCatalog::MUTATIONS.fetch("3G:4").fetch("bonuses"))
    assert AssimilationCatalog.possible_totals?(1, { "A" => 0, "B" => 0, "C" => 0 })
    assert AssimilationCatalog.possible_totals?(1, { "A" => 0, "B" => 0, "C" => 3 })
    assert_not AssimilationCatalog.possible_totals?(1, { "A" => 4, "B" => 4, "C" => 4 })
  end

  test "advancement refills determination grants assimilation point and spends symbols without touching XP" do
    @sheet.update!(determination_points: 0)
    token = SecureRandom.uuid
    event = start_assimilation(kind: "advancement", token: token)
    assert_equal 2, event.level
    assert_equal [ 8, 2, 8, 2 ], @sheet.reload.attributes.values_at(*AssimilationEvent::LEVEL_FIELDS)
    assert_equal event, start_assimilation(kind: "advancement", token: token)
    assimilation_change(event, "roll", A: 2, B: 0, C: 0)
    assimilation_change(event, "cards", F: "2,6")
    old_maximum = @sheet.reload.maximum_health
    purchase = assimilation_buy(event, "2F:1")
    assert_equal 2, @sheet.reload.aptitude_value("reaction")
    assert_equal 1, @sheet.reaction
    assert_equal purchase, assimilation_buy(event, "2F:1", token: purchase.request_token)
    @sheet.update!(health_points: @sheet.maximum_health - 4)
    old_health = @sheet.health_points
    potency_purchase = assimilation_buy(event, "6F:1")
    assert_equal old_maximum + 6, @sheet.reload.maximum_health
    assert_equal old_health + 6, @sheet.health_points
    assert_equal potency_purchase, assimilation_buy(event, "6F:1", token: potency_purchase.request_token)
    assert_equal old_health + 6, @sheet.reload.health_points
    assert_equal 100, @sheet.experience_points
    assimilation_change(event, "complete")
    assert event.reload.completed?
    assert_equal({ "A" => 0, "B" => 0, "C" => 0 }, event.remaining)
  end

  test "initial event preserves advanced stage levels and cannot be repeated" do
    @sheet.update_columns(assimilation_level: 2, determination_level: 8, determination_points: 8, assimilation_points: 2, advanced_stage_applied: true, initial_assimilation_level: 2)
    event = start_assimilation
    assert_equal 2, event.level
    assert_equal 2, @sheet.reload.assimilation_level
    assert_equal 8, @sheet.determination_level
    assert_raises(ManageAssimilation::Error) { start_assimilation }
    assert_raises(ManageAssimilation::Error) { start_assimilation(kind: "advancement") }
  end

  test "invalid rolls card counts unauthorized singulars prerequisites and overspending fail atomically" do
    event = start_assimilation
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "roll", A: 99, B: 0, C: 0) }
    assert event.reload.awaiting_roll?
    assimilation_change(event, "roll", A: 1, B: 0, C: 0)
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "cards", F: "2,3") }
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "cards", F: "2", I: "A") }
    assimilation_change(event, "cards", F: "2")
    assert_raises(ManageAssimilation::Error) { assimilation_buy(event, "3F:1") }
    assert_raises(ManageAssimilation::Error) { assimilation_buy(event, "2F:2") }
    assert_raises(ManageAssimilation::Error) { assimilation_buy(event, "2F:4") }
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "complete") }
    assimilation_buy(event, "2F:1")
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "roll", A: 0, B: 0, C: 0) }
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "cancel") }
    assert_raises(ManageAssimilation::Error) { assimilation_buy(event, "2F:1") }
    assert_equal 1, AcquiredMutation.active.count
  end

  test "physical modifiers require explanation preserve original result and are applied before clarity" do
    event = start_assimilation
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "roll", A: 1, B: 0, C: 0, modifier_A: 1) }
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "roll", A: 1, B: 0, C: 0, modifier_A: -2, justification: "Penalidade") }
    assimilation_change(event, "roll", A: 1, B: 0, C: 0, modifier_A: 1, modifier_C: 2, justification: "Efeitos resolvidos na mesa", clarity_of_purpose: "1")
    assert_equal({ "A" => 1, "B" => 0, "C" => 0 }, event.reload.raw_symbols)
    assert_equal({ "A" => 1, "B" => 0, "C" => 2 }, event.roll_modifiers)
    assert_equal({ "A" => 2, "B" => 0, "C" => 0 }, event.symbols)
    assert_equal "Efeitos resolvidos na mesa", event.roll_justification
    assert_equal 0, @sheet.reload.assimilation_pressure
  end

  test "mixed singular costs are spent by symbol and only master authorized cards are available" do
    event = start_assimilation(singular_cards: [ "AI" ])
    assimilation_change(event, "roll", A: 1, B: 1, C: 0)
    assimilation_change(event, "cards", F: "2", G: "2", I: "A")
    assimilation_buy(event, "AI:1")
    assert_equal({ "A" => 0, "B" => 0, "C" => 0 }, event.reload.remaining)
    assimilation_change(event, "complete")
    assert event.reload.completed?
  end

  test "clarity cancels current pressure and corrections do not double count it" do
    @sheet.update!(assimilation_pressure: 9)
    event = start_assimilation
    assimilation_change(event, "roll", A: 0, B: 0, C: 1)
    assert_equal 10, @sheet.reload.assimilation_pressure
    assimilation_change(event, "roll", A: 0, B: 0, C: 1)
    assert_equal 10, @sheet.reload.assimilation_pressure
    assimilation_change(event, "roll", A: 0, B: 0, C: 1, clarity_of_purpose: "1")
    assert_equal 9, @sheet.reload.assimilation_pressure
    assert_equal 0, event.reload.symbols.fetch("C")
  end

  test "only pressure spent on inopportune mutations remains after completion" do
    @sheet.update!(assimilation_pressure: 9)
    event = start_assimilation(singular_cards: [ "AI" ])
    assimilation_change(event, "roll", A: 1, B: 0, C: 1)
    assimilation_change(event, "cards", F: "2", H: "A", I: "A")
    assert_equal 10, @sheet.reload.assimilation_pressure
    assimilation_buy(event, "AI:2")
    assimilation_change(event, "complete")
    assert_equal 9, @sheet.reload.assimilation_pressure
    @sheet.update!(determination_points: 0)
    another = start_assimilation(kind: "advancement")
    assimilation_change(another, "roll", A: 0, B: 0, C: 1)
    assimilation_change(another, "cards", H: "A")
    assimilation_buy(another, "AH:1")
    assimilation_change(another, "complete")
    assert_equal 10, @sheet.reload.assimilation_pressure
  end

  test "permanent health increase adjusts capacity without healing current damage" do
    event = start_assimilation
    assimilation_change(event, "roll", A: 3, B: 0, C: 0)
    assimilation_change(event, "cards", F: "8,2,3")
    old_maximum = @sheet.reload.maximum_health
    old_health = @sheet.health_points
    assimilation_buy(event, "8F:3")
    assert_equal old_maximum + 6, @sheet.reload.maximum_health
    assert_equal old_health, @sheet.health_points
  end

  test "cancellation reverses the matching advance and rejects changed levels" do
    @sheet.update!(determination_points: 0)
    event = start_assimilation(kind: "advancement")
    assimilation_change(event, "roll", A: 0, B: 0, C: 1)
    assimilation_change(event, "cancel")
    assert event.reload.cancelled?
    assert_equal [ 9, 1, 0, 1 ], @sheet.reload.attributes.values_at(*AssimilationEvent::LEVEL_FIELDS)
    assert_equal 0, @sheet.assimilation_pressure
    event = start_assimilation(kind: "advancement")
    @sheet.update!(determination_points: 0)
    start_assimilation(kind: "advancement")
    assert_raises(ManageAssimilation::Error) { assimilation_change(event, "cancel") }
    assert_equal 3, @sheet.reload.assimilation_level
    assert_not event.reload.cancelled?
  end

  test "numeric bonuses can exceed ordinary cap and history restoration removes and restores mutation state" do
    @sheet.update_columns(reaction: 5)
    event = start_assimilation
    assimilation_change(event, "roll", A: 1, B: 0, C: 0)
    assimilation_change(event, "cards", F: "2")
    assimilation_buy(event, "2F:1")
    assert_equal 6, @sheet.reload.aptitude_value("reaction")
    purchase_entry = @sheet.history_entries.last
    assert_equal :reviewed, restore_before_assimilation_entry(purchase_entry)
    assert_equal 5, @sheet.reload.aptitude_value("reaction")
    assert_equal 0, @sheet.acquired_mutations.active.count
    assert_equal 1, event.reload.remaining.fetch("A")
    restoration_entry = @sheet.history_entries.last
    assert_equal :reviewed, restore_before_assimilation_entry(restoration_entry)
    assert_equal 6, @sheet.reload.aptitude_value("reaction")
    assert_equal 1, @sheet.acquired_mutations.active.count
    assert_equal 0, event.reload.remaining.fetch("A")
  end

  test "permanent knowledge bonus may exceed five without changing the XP upgrades" do
    3.times { buy_level("biology") }
    event = start_assimilation
    assimilation_change(event, "roll", A: 1, B: 0, C: 0)
    assimilation_change(event, "cards", F: "9")
    assimilation_buy(event, "9F:1")
    assert_equal 6, @sheet.reload.aptitude_value("biology")
    assert_equal 3, @sheet.campaign_upgrade_count("biology")
    assert @sheet.valid?
  end

  test "legacy snapshot restoration reverses later events without leaving bonuses or budget" do
    event = start_assimilation
    entry = @sheet.history_entries.last
    old = entry.before_snapshot.deep_dup
    %w[assimilation_events acquired_mutations].each { |key| old.delete(key) }
    %w[mutation_bonuses assimilation_pressure initial_assimilation_level].each { |key| old.fetch("attributes").delete(key) }
    entry.update!(before_snapshot: old)
    assimilation_change(event, "roll", A: 1, B: 0, C: 0)
    assimilation_change(event, "cards", F: "6")
    assimilation_buy(event, "6F:1")
    assert_equal :reviewed, restore_before_assimilation_entry(entry)
    assert event.reload.reverted?
    assert_empty @sheet.reload.mutation_bonuses
    assert_equal 0, @sheet.acquired_mutations.active.count
    assert_raises(ManageAssimilation::Error) { assimilation_buy(event, "6F:1") }
  end

  test "history failure rolls back event advancement and mutation purchases" do
    @sheet.update!(determination_points: 0)
    callback = -> { raise "history unavailable" }
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { start_assimilation(kind: "advancement") }
    assert_equal 1, @sheet.reload.assimilation_level
    assert_equal 0, @sheet.assimilation_events.count
    CharacterSheetHistoryEntry.skip_callback(:create, :before, callback)
    callback = nil
    event = start_assimilation
    assimilation_change(event, "roll", A: 1, B: 0, C: 0)
    assimilation_change(event, "cards", F: "2")
    callback = -> { raise "history unavailable" }
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    assert_raises(RuntimeError) { assimilation_buy(event, "2F:1") }
    assert_equal 0, @sheet.reload.acquired_mutations.count
    assert_empty @sheet.mutation_bonuses
    assert_equal 1, event.reload.remaining.fetch("A")
  ensure
    CharacterSheetHistoryEntry.skip_callback(:create, :before, callback) if callback
  end

  test "mutation bonus does not prevent refunding XP levels and acquired mutations cannot repeat" do
    purchase = buy_level("biology")
    event = start_assimilation
    assimilation_change(event, "roll", A: 1, B: 0, C: 0)
    assimilation_change(event, "cards", F: "9")
    assimilation_buy(event, "9F:1")
    assert_equal 4, @sheet.reload.aptitude_value("biology")
    ExperienceShop.refund(sheet: @sheet, actor: @member.user, purchase_id: purchase.id)
    assert_equal 3, @sheet.reload.aptitude_value("biology")
    assert_equal 100, @sheet.experience_points
    assimilation_change(event, "complete")
    @sheet.update!(determination_points: 0)
    another = start_assimilation(kind: "advancement")
    assimilation_change(another, "roll", A: 1, B: 0, C: 0)
    assimilation_change(another, "cards", F: "9")
    assert_raises(ManageAssimilation::Error) { assimilation_buy(another, "9F:1") }
  end
end
