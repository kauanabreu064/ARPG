require "test_helper"

class CharacterSheetRestorationRequestsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @campaign.character_creation!
    @master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    @sheet = @membership.character_sheet
    @sheet.update!(name: "Lia", age: 30, generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso", initial_equipment_package: "nomade",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      characteristic_keys: %w[piloto],
      personal_purposes_attributes: [ { description: "Abrigo antigo" } ], creation_completed: true)
    @own = @membership.collective_purpose_proposals.first!
    @other = @master.collective_purpose_proposals.create!(description: "Meta da mesa antiga")
    @membership.update!(collective_proposals_submitted_at: Time.current)
    @master.update!(collective_proposals_submitted_at: Time.current)
    assert @membership.save_collective_selection(@other.id, confirm: true)
    @campaign.in_progress!
    update_health(19)
    @entry = @sheet.history_entries.last!
  end

  test "owner requests persisted target and duplicate submission reuses pending request" do
    sign_in_as(@membership.user)
    assert_difference("CharacterSheetRestorationRequest.count", 1) do
      post requests_url, params: { history_entry_id: @entry.id, status: "approved", requested_by_id: @master.user_id }
    end
    request = CharacterSheetRestorationRequest.last!
    assert_equal @membership.user_id, request.requested_by_id
    assert request.pending?
    assert_equal 19, request.requested_snapshot.dig("attributes", "health_points")
    assert_equal @entry.id, request.history_entry_id
    assert_no_difference("CharacterSheetRestorationRequest.count") { post requests_url, params: { history_entry_id: @entry.id } }
    get requests_url
    assert_response :success
    assert_select "a.restoration-request[data-status=pending][href='#{campaign_character_sheet_restoration_request_path(@campaign, request)}']", count: 1
    assert_select ".restoration-request h2", text: "Antes de #{@entry.change_lines.join('; ')}"

    get request_url(request)
    assert_response :success
    assert_select "main form", count: 0
  end

  test "master approves complete individual state after seeing later changes and preserves collectives" do
    request = create_request
    update_health(15)
    @sheet.reload.update!(name: "Nome recente", experience_points: 1, initial_equipment_package: "curandeiro")
    @sheet.personal_purposes.find_by!(description: "Abrigo antigo").update!(description: "Abrigo novo")
    @own.update!(description: "Meta própria atual")
    @other.update!(description: "Meta coletiva atual")
    collective = @membership.reload.collective_purpose_selection.attributes

    token = inspect_as_master(request)
    assert_select "#later-changes", text: /Experiência/
    assert_select "#later-changes", text: /Nome recente/
    assert_select "#later-changes p", text: /dados coletivos também mudaram/
    assert_difference("CharacterSheetHistoryEntry.count", 1) { review(request, token: token) }
    assert_redirected_to request_url(request)
    @sheet.reload
    assert_equal [ "Lia", 24, 6, "nomade" ], [ @sheet.name, @sheet.health_points, @sheet.experience_points, @sheet.initial_equipment_package ]
    assert @sheet.personal_purposes.exists?(description: "Abrigo antigo")
    assert_equal collective, @membership.reload.collective_purpose_selection.attributes
    assert_equal "Meta própria atual", @own.reload.description
    assert_equal "Meta coletiva atual", @other.reload.description
    assert request.reload.approved?
    assert_equal @master.user_id, request.reviewed_by_id
    assert_not_nil request.reviewed_at
    history = @sheet.history_entries.last!
    assert_equal "restoration", history.event_type
    assert_equal @master.user, history.actor
    assert_equal 15, history.before_snapshot.dig("attributes", "health_points")
    assert_equal [ 1, 6 ], history.field_changes.fetch("experience_points")
    assert_equal @entry.before_snapshot, @entry.reload.before_snapshot
    assert_no_difference("CharacterSheetHistoryEntry.count") { review(request, token: token) }
    assert request.reload.approved?
  end

  test "rejection records decision but does not change sheet or add history" do
    request = create_request
    token = inspect_as_master(request)
    before = @sheet.reload.attributes
    assert_no_difference("CharacterSheetHistoryEntry.count") { review(request, token: token, decision: "reject") }
    assert request.reload.rejected?
    assert_equal before, @sheet.reload.attributes
    assert_equal @master.user_id, request.reviewed_by_id
  end

  test "new changes during review require refreshed view but not a new request" do
    request = create_request
    token = inspect_as_master(request)
    update_health(12)
    sign_in_as(@master.user)
    review(request, token: token)
    assert request.reload.pending?
    assert_equal 12, @sheet.reload.health_points
    follow_redirect!
    assert_select "p", text: /Confira as diferenças e confirme novamente/
    fresh_token = inspect_as_master(request)
    assert_difference("CharacterSheetHistoryEntry.count", 1) { review(request, token: fresh_token) }
    assert request.reload.approved?
    assert_equal 24, @sheet.reload.health_points
  end

  test "player and external master cannot decide or inspect another player's request" do
    request = create_request
    sign_in_as(@membership.user)
    review(request, token: request.review_token(CharacterSheetSnapshot.capture(@sheet.reload)))
    assert_response :not_found
    assert request.reload.pending?
    user = User.create!(email_address: "restore-outsider@example.com", password: "password")
    @campaign.campaign_memberships.create!(user: user, role: :player)
    sign_in_as(user)
    get request_url(request)
    assert_response :not_found
    get requests_url
    assert_response :success
    assert_select "li", count: 0
    post requests_url, params: { history_entry_id: @entry.id }
    assert_response :not_found
    membership = @campaign.campaign_memberships.find_by!(user: user)
    membership.destroy!
    campaigns(:two).campaign_memberships.create!(user: user, role: :master)
    get request_url(request)
    assert_response :not_found
    review(request, token: "forged")
    assert_response :not_found
  end

  test "requests and decisions require an ongoing campaign but history remains accessible" do
    request = create_request
    token = inspect_as_master(request)
    %i[character_creation finished].each do |status|
      @campaign.update!(status: status)
      sign_in_as(@membership.user)
      assert_no_difference("CharacterSheetRestorationRequest.count") do
        post requests_url, params: { history_entry_id: @entry.id }
      end
      assert_redirected_to campaign_url(@campaign)
      get campaign_character_sheet_history_entry_url(@campaign, membership_id: @membership.id, id: @entry.id)
      assert_response :success
      assert_select "main form", count: 0
      sign_in_as(@master.user)
      get request_url(request)
      assert_response :success
      assert_select "main form", count: 0
      assert_no_difference("CharacterSheetHistoryEntry.count") { review(request, token: token) }
      assert request.reload.pending?
      assert_equal 19, @sheet.reload.health_points
    end
  end

  test "wrong token and unsupported decision cannot change state" do
    request = create_request
    sign_in_as(@master.user)
    review(request, token: "forged")
    assert request.reload.pending?
    token = inspect_as_master(request)
    review(request, token: token, decision: "anything")
    assert request.reload.pending?
    assert_equal 19, @sheet.reload.health_points
  end

  test "failure writing restoration history rolls back sheet purposes and decision" do
    request = create_request
    @sheet.reload.update!(experience_points: 2)
    @sheet.personal_purposes.find_by!(description: "Abrigo antigo").update!(description: "Não perder")
    token = request.review_token(CharacterSheetSnapshot.capture(@sheet))
    before = @sheet.attributes
    fake_history = Object.new
    def fake_history.create!(**)
      raise ActiveRecord::StatementInvalid, "Simulated history failure"
    end
    sheet = @sheet
    sheet.define_singleton_method(:history_entries) { fake_history }
    request.define_singleton_method(:character_sheet) { sheet }
    assert_no_difference("CharacterSheetHistoryEntry.count") do
      assert_raises(ActiveRecord::StatementInvalid) do
        ReviewCharacterSheetRestoration.call(request: request, actor: @master.user, decision: "approve", token: token)
      end
    end
    assert_equal before, @sheet.reload.attributes
    assert @sheet.personal_purposes.exists?(description: "Não perder")
    assert request.reload.pending?
  end

  private

  def create_request
    sign_in_as(@membership.user)
    post requests_url, params: { history_entry_id: @entry.id }
    assert_response :redirect
    CharacterSheetRestorationRequest.last!
  end

  def inspect_as_master(request)
    sign_in_as(@master.user)
    get request_url(request)
    assert_response :success
    token = nil
    assert_select "input[name=review_token]" do |elements|
      token = elements.first["value"]
    end
    token
  end

  def update_health(value)
    sign_in_as(@membership.user)
    patch campaign_character_sheet_resources_url(@campaign), params: { character_sheet: { health_points: value } }
    assert_response :redirect
  end

  def requests_url
    campaign_character_sheet_restoration_requests_url(@campaign)
  end

  def request_url(request)
    campaign_character_sheet_restoration_request_url(@campaign, request)
  end

  def review(request, token:, decision: "approve")
    patch review_campaign_character_sheet_restoration_request_url(@campaign, request), params: { decision: decision, review_token: token }
  end
end
