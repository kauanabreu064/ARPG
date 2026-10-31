require "test_helper"
require_relative "../test_helpers/shop_test_helper"

class ExperienceShopTest < ActiveSupport::TestCase
  include ShopTestHelper
  setup { prepare_shop }

  test "campaign levels use effective level costs and never change initial allocations" do
    @sheet.update!(initial_aptitude_upgrades: { biology: 1 })
    purchase = buy_level("biology")
    assert_equal [ 3, 4, 8 ], [ purchase.from_level, purchase.to_level, purchase.cost ]
    assert_equal 92, @sheet.reload.experience_points
    assert_equal 2, @sheet.biology
    assert_equal 1, @sheet.aptitude_upgrade_count("biology")
    assert_equal 4, @sheet.aptitude_value("biology")
    assert_equal 1, @sheet.campaign_upgrade_count("biology")
  end

  test "retries cannot charge twice and stale level offers are rejected" do
    token = SecureRandom.uuid
    purchase = buy_level("biology", token: token)
    assert_no_difference("ShopPurchase.count") do
      assert_equal purchase.id, buy_level("biology", token: token, level: 2).id
    end
    assert_equal 94, @sheet.reload.experience_points
    assert_raises(ExperienceShop::Error) { buy_level("biology", level: 2) }
    assert_equal 94, @sheet.reload.experience_points
  end

  test "insufficient funds invalid categories and levels above five are blocked" do
    @sheet.update!(experience_points: 0)
    assert_raises(ExperienceShop::Error) { buy_level("biology") }
    @sheet.reload.update!(experience_points: 100)
    assert_raises(ExperienceShop::Error) { buy_level("potency") }
    3.times { buy_level("biology") }
    assert_equal 5, @sheet.reload.aptitude_value("biology")
    assert_raises(ExperienceShop::Error) { buy_level("biology") }
  end

  test "master approval completes trait purchase and charges XP once" do
    request = request_trait("cavaleiro")
    assert_raises(ExperienceShop::Error) { buy_trait(request) }
    assert_equal 100, @sheet.reload.experience_points
    request.review_by(actor: @master.user, decision: "approve")
    purchase = @sheet.shop_purchases.last!
    assert_equal "characteristic", purchase.kind
    assert_equal @master.user.id, @sheet.history_entries.last!.actor_id
    assert_raises(ExperienceShop::Error) { request.review_by(actor: @master.user, decision: "approve") }
    assert request.reload.purchased?
    assert_equal %w[piloto], @sheet.reload.characteristic_keys
    assert_equal %w[cavaleiro], @sheet.campaign_characteristic_keys
    assert_equal 99, @sheet.experience_points
    assert_raises(ExperienceShop::Error) { buy_trait(request) }
    assert_equal 99, @sheet.reload.experience_points
  end

  test "only shop purchases are refundable once and later aptitude levels go first" do
    lower = buy_level("biology")
    upper = buy_level("biology")
    assert_raises(ExperienceShop::Error) { ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: lower.id) }
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: upper.id)
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: lower.id)
    assert_equal 100, @sheet.reload.experience_points
    assert_equal 2, @sheet.aptitude_value("biology")
    assert_raises(ExperienceShop::Error) { ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: lower.id) }
    assert_equal 100, @sheet.reload.experience_points
    assert_equal %w[piloto], @sheet.characteristic_keys
  end

  test "refund cannot invalidate prerequisites of a retained characteristic" do
    skill = buy_level("geography")
    request = request_trait("batedor")
    request.review_by(actor: @master.user, decision: "approve")
    trait = @sheet.shop_purchases.last!
    assert_raises(ActiveRecord::RecordInvalid) { ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: skill.id) }
    assert_equal 2, @sheet.reload.aptitude_value("geography")
    assert skill.reload.active?
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: trait.id)
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: skill.id)
    assert_equal 100, @sheet.reload.experience_points
  end

  test "rejected requests invalid senses initial-only and already owned traits cannot be bought" do
    request = request_trait("cavaleiro")
    request.review_by(actor: @master.user, decision: "reject")
    assert_raises(ExperienceShop::Error) { buy_trait(request) }
    assert_raises(ActiveRecord::RecordInvalid) { request_trait("estagio_avancado") }
    assert_raises(ActiveRecord::RecordInvalid) { request_trait("sentido_agucado") }
    assert_raises(ExperienceShop::Error) { request_trait("piloto") }
    sense = request_trait("sentido_agucado", sense: "hearing")
    sense.review_by(actor: @master.user, decision: "approve")
    assert_equal "hearing", @sheet.reload.keen_sense
  end

  test "history includes complete predecessor for purchase and refund" do
    purchase = buy_level("biology")
    entry = @sheet.history_entries.last!
    assert_equal "shop_purchase", entry.event_type
    assert_equal [ "Compra: Biologia (−6 XP)" ], entry.change_lines
    assert_equal 100, entry.before_snapshot.dig("attributes", "experience_points")
    assert_equal [], entry.before_snapshot.fetch("shop_purchases")
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: purchase.id)
    entry = @sheet.history_entries.last!
    assert_equal [ "Estorno: Biologia (+6 XP)" ], entry.change_lines
    assert_equal "active", entry.before_snapshot.fetch("shop_purchases").first.fetch("status")
  end

  test "restoration to before purchase cannot create a second refund" do
    purchase = buy_level("biology")
    source = @sheet.history_entries.last!
    restore_from(source)
    assert_equal 100, @sheet.reload.experience_points
    assert_equal 2, @sheet.aptitude_value("biology")
    assert purchase.reload.reverted?
    assert_raises(ExperienceShop::Error) { ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: purchase.id) }
  end

  test "restoration to before refund reactivates the paid investment consistently" do
    purchase = buy_level("biology")
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: purchase.id)
    source = @sheet.history_entries.last!
    restore_from(source)
    assert_equal 94, @sheet.reload.experience_points
    assert_equal 3, @sheet.aptitude_value("biology")
    assert purchase.reload.active?
    ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: purchase.id)
    assert_equal 100, @sheet.reload.experience_points
  end

  test "legacy snapshots without shop fields remove campaign benefits without extra refund" do
    purchase = buy_level("biology")
    source = @sheet.history_entries.last!
    legacy = source.before_snapshot.deep_dup
    legacy.delete("shop_purchases")
    legacy["attributes"].delete("campaign_aptitude_upgrades")
    legacy["attributes"].delete("campaign_characteristic_keys")
    source.update!(before_snapshot: legacy)
    restore_from(source)
    assert_equal 100, @sheet.reload.experience_points
    assert_equal 2, @sheet.aptitude_value("biology")
    assert purchase.reload.reverted?
    assert_raises(ExperienceShop::Error) { ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: purchase.id) }
  end

  test "another sheet's purchase cannot be refunded through the player's shop" do
    foreign = character_sheets(:two).shop_purchases.create!(kind: "aptitude", item_key: "biology",
      item_name: "Biologia", cost: 2, from_level: 0, to_level: 1, request_token: SecureRandom.uuid)
    assert_raises(ActiveRecord::RecordNotFound) do
      ExperienceShop.refund(sheet: @sheet.reload, actor: @member.user, purchase_id: foreign.id)
    end
    assert_equal 100, @sheet.reload.experience_points
    assert foreign.reload.active?
  end

  test "purchase and approval remain unchanged if history cannot be written" do
    request = request_trait("cavaleiro")
    callback = lambda do |entry|
      if entry.event_type == "shop_purchase"
        entry.errors.add(:base, "Falha simulada")
        raise ActiveRecord::RecordInvalid.new(entry)
      end
    end
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    begin
      assert_no_difference("ShopPurchase.count") do
        assert_raises(ActiveRecord::RecordInvalid) { request.review_by(actor: @master.user, decision: "approve") }
      end
      assert_equal 100, @sheet.reload.experience_points
      assert_equal [], @sheet.campaign_characteristic_keys
      assert request.reload.pending?
    ensure
      CharacterSheetHistoryEntry.skip_callback(:create, :before, callback)
    end
  end

  test "approval keeps request pending when funds or requirements changed" do
    request = request_trait("cavaleiro")
    @sheet.update!(experience_points: 0)
    assert_no_difference("ShopPurchase.count") do
      assert_raises(ExperienceShop::Error) { request.review_by(actor: @master.user, decision: "approve") }
    end
    assert request.reload.pending?
    assert_nil request.reviewed_by
    assert_equal [], @sheet.reload.campaign_characteristic_keys
    @sheet.update!(experience_points: 100)
    request = request_trait("batedor")
    assert_raises(ExperienceShop::Error) { request.review_by(actor: @master.user, decision: "approve") }
    assert request.reload.pending?
    assert_equal 100, @sheet.reload.experience_points
  end

  private

  def restore_from(entry)
    request = CharacterSheetRestorationRequest.request_for(sheet: @sheet.reload, entry: entry, actor: @member.user)
    token = request.review_token(CharacterSheetSnapshot.capture(@sheet.reload))
    assert_equal :reviewed, ReviewCharacterSheetRestoration.call(request: request, actor: @master.user, decision: "approve", token: token)
  end
end
