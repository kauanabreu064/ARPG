require "test_helper"

class ExperienceAdjustmentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @player = campaign_memberships(:one)
    @campaign = @player.campaign
    @campaign.in_progress!
    @master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    @sheet = @player.character_sheet
    @sheet.update!(name: "Lia", age: 30, generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso", initial_equipment_package: "nomade",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      personal_purposes_attributes: [ { description: "Abrigo" } ], creation_completed: true)
    sign_in_as(@master.user)
  end

  test "master grants XP and player sees the operation in own history" do
    get new_campaign_experience_adjustment_url(@campaign)
    assert_response :success
    assert_select "input[type=checkbox][value=?]", @player.id.to_s, count: 1
    before = @sheet.attributes
    assert_difference([ "ExperienceAdjustment.count", "CharacterSheetHistoryEntry.count" ], 1) { adjust(amount: 5) }
    batch = ExperienceAdjustment.last!
    assert_redirected_to campaign_experience_adjustment_url(@campaign, batch)
    assert_equal 12, @sheet.reload.experience_points
    assert_equal before.except("experience_points", "updated_at"), @sheet.attributes.except("experience_points", "updated_at")
    entry = @sheet.history_entries.last!
    assert_equal @master.user, entry.actor
    assert_equal @master.user.email_address, entry.actor_label
    assert_equal 7, entry.before_snapshot.dig("attributes", "experience_points")
    assert_equal [ "+5 de XP (7 → 12)" ], entry.change_lines
    sign_in_as(@player.user)
    get campaign_character_sheet_history_url(@campaign, membership_id: @player.id)
    assert_response :success
    assert_select "a", text: "+5 de XP (7 → 12)"
  end

  test "batch grants once per selected player and withdrawal may reach zero" do
    peer, sheet = add_peer
    assert_difference("CharacterSheetHistoryEntry.count", 2) { adjust(amount: 3, targets: [ @player.id, peer.id, @player.id ]) }
    assert_equal [ 10, 10 ], [ @sheet.reload.experience_points, sheet.reload.experience_points ]
    adjust(direction: "withdraw", amount: 10, targets: [ @player.id, peer.id ])
    assert_response :redirect
    assert_equal [ 0, 0 ], [ @sheet.reload.experience_points, sheet.reload.experience_points ]
    assert_equal [ "−10 de XP (10 → 0)" ], @sheet.history_entries.last!.change_lines
  end

  test "spent XP must be undone before withdrawal and batch stays atomic" do
    peer, sheet = add_peer
    sheet.update!(experience_points: 1)
    assert_no_difference([ "ExperienceAdjustment.count", "CharacterSheetHistoryEntry.count" ]) do
      adjust(direction: "withdraw", amount: 2, targets: [ @player.id, peer.id ])
    end
    assert_response :unprocessable_entity
    assert_select "p", text: /Desfaça investimentos antes de retirar/
    assert_equal [ 7, 1 ], [ @sheet.reload.experience_points, sheet.reload.experience_points ]
  end

  test "retries cannot duplicate a grant and token cannot be reused for a different operation" do
    token = SecureRandom.uuid
    adjust(amount: 5, token: token)
    assert_no_difference([ "ExperienceAdjustment.count", "CharacterSheetHistoryEntry.count" ]) do
      adjust(amount: 5, token: token)
    end
    assert_response :redirect
    assert_equal 12, @sheet.reload.experience_points
    adjust(amount: 1, token: token)
    assert_response :unprocessable_entity
    assert_equal 12, @sheet.reload.experience_points
  end

  test "rejects invalid amounts directions tokens and empty targets" do
    [ 0, -1, "1.5", "abc", "", 2_147_483_648 ].each do |amount|
      adjust(amount: amount)
      assert_response :unprocessable_entity
    end
    adjust(direction: "inventado", amount: 1)
    assert_response :unprocessable_entity
    adjust(amount: 1, token: "forged")
    assert_response :unprocessable_entity
    adjust(amount: 1, targets: [])
    assert_response :unprocessable_entity
    assert_equal 7, @sheet.reload.experience_points
    assert_equal 0, ExperienceAdjustment.count
  end

  test "rejects foreign master incomplete or missing targets without changing others" do
    peer, sheet = add_peer
    sheet.update!(creation_completed: false)
    [ [ @player.id, campaign_memberships(:two).id ], [ @master.id ], [ peer.id ], [ 99999999 ], [ "bad" ] ].each do |targets|
      adjust(amount: 2, targets: targets)
      assert_response :unprocessable_entity
    end
    assert_equal 7, @sheet.reload.experience_points
    assert_equal 0, ExperienceAdjustment.count
  end

  test "player and external accounts cannot grant withdraw or view batch ledger" do
    adjust(amount: 1)
    batch = ExperienceAdjustment.last!
    sign_in_as(@player.user)
    get new_campaign_experience_adjustment_url(@campaign)
    assert_response :not_found
    get campaign_experience_adjustments_url(@campaign)
    assert_response :not_found
    get campaign_experience_adjustment_url(@campaign, batch)
    assert_response :not_found
    adjust(amount: 100)
    assert_response :not_found
    assert_equal 8, @sheet.reload.experience_points
    sign_in_as(@master.user)
    get new_campaign_experience_adjustment_url(campaigns(:two))
    assert_response :not_found
  end

  test "outside ongoing campaigns operations are blocked but ledger remains readable" do
    adjust(amount: 1)
    batch = ExperienceAdjustment.last!
    %i[character_creation finished].each do |status|
      @campaign.update!(status: status)
      assert_no_difference("ExperienceAdjustment.count") { adjust(amount: 2) }
      assert_redirected_to campaign_url(@campaign)
      get campaign_experience_adjustment_url(@campaign, batch)
      assert_response :success
    end
    assert_equal 8, @sheet.reload.experience_points
  end

  test "history failure on second target rolls back the entire operation" do
    peer, sheet = add_peer
    calls = 0
    callback = lambda do |entry|
      if entry.event_type == "experience_adjustment"
        calls += 1
        if calls == 2
          entry.errors.add(:base, "Falha simulada no segundo histórico")
          raise ActiveRecord::RecordInvalid.new(entry)
        end
      end
    end
    CharacterSheetHistoryEntry.set_callback(:create, :before, callback)
    begin
      assert_no_difference([ "ExperienceAdjustment.count", "CharacterSheetHistoryEntry.count" ]) do
        adjust(amount: 5, targets: [ @player.id, peer.id ])
      end
      assert_response :unprocessable_entity
      assert_equal [ 7, 7 ], [ @sheet.reload.experience_points, sheet.reload.experience_points ]
    ensure
      CharacterSheetHistoryEntry.skip_callback(:create, :before, callback)
    end
  end

  test "anonymous visitor must sign in" do
    sign_out
    get new_campaign_experience_adjustment_url(@campaign)
    assert_redirected_to new_session_url
  end

  private

  def adjust(direction: "grant", amount:, targets: [ @player.id ], token: SecureRandom.uuid)
    post campaign_experience_adjustments_url(@campaign), params: {
      experience_adjustment: { direction: direction, amount: amount, target_membership_ids: targets.map(&:to_s), request_token: token }
    }
  end

  def add_peer
    user = User.create!(email_address: "xp-peer@example.com", password: "password")
    member = @campaign.campaign_memberships.create!(user: user, role: :player)
    sheet = @sheet.dup
    sheet.campaign_membership = member
    sheet.creation_completed = false
    sheet.personal_purposes.build(description: "Um")
    sheet.personal_purposes.build(description: "Dois")
    sheet.save!
    sheet.update!(creation_completed: true)
    [ member, sheet ]
  end
end
