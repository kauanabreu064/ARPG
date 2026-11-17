require "test_helper"

class CollectivePurposeSelectionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @player = campaign_memberships(:one)
    @campaign = @player.campaign
    @campaign.update!(status: :character_creation)
    @master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    @player.character_sheet.update!(
      name: "Explorador", age: 30, initial_equipment_package: "sobrevivente", generation: :pre_collapse,
      significant_event: "Colapso", occupation: "Mecânico",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      personal_purposes_attributes: [ { description: "Abrigo" } ], creation_completed: true
    )
    @own = @player.collective_purpose_proposals.first!
    @other = @master.collective_purpose_proposals.create!(description: "Comunidade")
    @player.update!(collective_proposals_submitted_at: Time.current)
    @master.update!(collective_proposals_submitted_at: Time.current)
    sign_in_as(@player.user)
  end

  test "lists only other participants proposals" do
    get edit_campaign_collective_purpose_selection_url(@campaign)
    assert_response :success
    assert_select "input[type=radio]", count: 1
    assert_select "input[type=radio][value=?]", @other.id.to_s
  end

  test "draft choice does not complete preparation and confirmation locks it" do
    choose(@other)
    assert_redirected_to edit_campaign_collective_purpose_selection_url(@campaign)
    assert_not @campaign.reload.all_players_ready?
    assert_nil @player.reload.collective_purpose_selection.confirmed_at

    choose(@other, confirm: true)
    assert_redirected_to edit_campaign_collective_purpose_selection_url(@campaign)
    assert @campaign.reload.all_players_ready?
    follow_redirect!
    assert_select "input[type=radio]", count: 0

    choose(@own, confirm: true)
    assert_response :unprocessable_entity
    assert_equal @other.id, @player.reload.collective_purpose_selection.collective_purpose_proposal_id
  end

  test "rejects own proposal and proposals from another campaign" do
    [ @own, collective_purpose_proposals(:two) ].each do |proposal|
      assert_no_difference("CollectivePurposeSelection.count") { choose(proposal, confirm: true) }
      assert_response :unprocessable_entity
    end
  end

  test "submitting without choosing any proposal shows an error instead of failing" do
    [ {}, { confirm: "true" } ].each do |extra|
      patch campaign_collective_purpose_selection_url(@campaign), params: extra
      assert_response :unprocessable_entity
      assert_select "form.collective-choice-form"
      assert_select ".collective-errors", text: "Escolha uma proposta antes de continuar."
    end
    assert_not @campaign.reload.all_players_ready?
  end

  test "rejects an empty confirmation" do
    choose(nil, confirm: true)
    assert_response :unprocessable_entity
    assert_not @campaign.reload.all_players_ready?
  end

  test "waits for master submission" do
    @master.update!(collective_proposals_submitted_at: nil)
    get edit_campaign_collective_purpose_selection_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
    assert_no_difference("CollectivePurposeSelection.count") { choose(@other, confirm: true) }
    assert_redirected_to campaign_url(@campaign)
  end

  test "master cannot choose" do
    sign_in_as(@master.user)
    assert_no_difference("CollectivePurposeSelection.count") { choose(@own, confirm: true) }
    assert_redirected_to campaign_url(@campaign)
  end

  test "cannot choose after start or in another campaign" do
    @campaign.in_progress!
    assert_no_difference("CollectivePurposeSelection.count") { choose(@other, confirm: true) }
    assert_redirected_to campaign_url(@campaign)
    get edit_campaign_collective_purpose_selection_url(campaigns(:two))
    assert_response :not_found
  end

  test "player proposal needs another confirmed player while master needs two" do
    user = User.create!(email_address: "third@example.com", password: "password")
    member = @campaign.campaign_memberships.create!(user: user, role: :player)
    sheet = @player.character_sheet.dup
    sheet.campaign_membership = member
    sheet.creation_completed = false
    sheet.personal_purposes.build(description: "Um")
    sheet.personal_purposes.build(description: "Dois")
    sheet.save!
    sheet.update!(creation_completed: true)
    member.collective_purpose_proposals.create!(description: "Buscar alimentos")
    member.update!(collective_proposals_submitted_at: Time.current)

    assert_not @own.active?
    assert member.save_collective_selection(@own.id)
    assert_not @own.active?
    assert member.save_collective_selection(@own.id, confirm: true)
    assert @own.active?

    assert @player.save_collective_selection(@other.id, confirm: true)
    assert_not @other.active?

    # Arrange the separate case where both players adhered to the master's proposal.
    member.collective_purpose_selection.destroy!
    member.reload
    assert member.save_collective_selection(@other.id, confirm: true)
    assert @other.active?
  end

  test "inert own purpose can be replaced after all confirmations" do
    prepare_replacement
    assert_not @own.active?
    assert @campaign.reload.all_players_ready?
    get edit_campaign_collective_purpose_selection_url(@campaign)
    assert_select "select[name=?]", "collective_purpose_selection[replacement_proposal_id]", count: 1

    replace_with(@alternative)
    assert_redirected_to edit_campaign_collective_purpose_selection_url(@campaign)
    selection = @player.reload.collective_purpose_selection
    assert_equal [ @alternative.id, @other.id ], selection.current_purposes.map(&:id)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "#collective-purposes li", count: 2
    assert_select "#collective-purposes li", text: /Explorar a região/
    assert_select "#collective-purposes li", text: /Comunidade/
    assert_select "#collective-purposes li", text: /MyText/, count: 0
    assert @alternative.reload.active?
    assert_not @own.reload.active?
    assert @campaign.reload.all_players_ready?
    get edit_campaign_collective_purpose_selection_url(@campaign)
    assert_select "select", count: 0

    replace_with(@alternative)
    assert_redirected_to edit_campaign_collective_purpose_selection_url(@campaign)
    assert_equal @alternative.id, selection.reload.replacement_proposal_id
  end

  test "rejects own, already selected, foreign, missing and blank replacement" do
    prepare_replacement
    [ @own, @other, collective_purpose_proposals(:two), nil ].each do |proposal|
      replace_with(proposal)
      assert_response :unprocessable_entity
      assert_nil @player.reload.collective_purpose_selection.replacement_proposal_id
    end
  end

  test "replacement waits for everyone's confirmation and remains optional" do
    prepare_replacement(confirm_other: false)
    replace_with(@alternative)
    assert_response :unprocessable_entity
    assert_nil @player.reload.collective_purpose_selection.replacement_proposal_id
    assert @additional.save_collective_selection(@other.id, confirm: true)
    assert @campaign.reload.all_players_ready?
  end

  test "an active own purpose cannot be abandoned" do
    prepare_replacement(other_choice: :own)
    assert @own.active?
    replace_with(@alternative)
    assert_response :unprocessable_entity
    assert_nil @player.reload.collective_purpose_selection.replacement_proposal_id
  end

  test "master and started campaigns cannot replace purposes" do
    prepare_replacement
    sign_in_as(@master.user)
    replace_with(@alternative)
    assert_redirected_to campaign_url(@campaign)
    sign_in_as(@player.user)
    @campaign.in_progress!
    replace_with(@alternative)
    assert_redirected_to campaign_url(@campaign)
    assert_nil @player.reload.collective_purpose_selection.replacement_proposal_id
  end

  private

  def prepare_replacement(confirm_other: true, other_choice: :master)
    user = User.create!(email_address: "replacement@example.com", password: "password")
    @additional = @campaign.campaign_memberships.create!(user: user, role: :player)
    sheet = @player.character_sheet.dup
    sheet.campaign_membership = @additional
    sheet.creation_completed = false
    sheet.personal_purposes.build(description: "Um")
    sheet.personal_purposes.build(description: "Dois")
    sheet.save!
    sheet.update!(creation_completed: true)
    @alternative = @additional.collective_purpose_proposals.create!(description: "Explorar a região")
    @additional.update!(collective_proposals_submitted_at: Time.current)
    assert @player.save_collective_selection(@other.id, confirm: true)
    assert @additional.save_collective_selection(other_choice == :own ? @own.id : @other.id, confirm: confirm_other)
  end

  def replace_with(proposal)
    patch replace_campaign_collective_purpose_selection_url(@campaign), params: {
      collective_purpose_selection: { replacement_proposal_id: proposal&.id }
    }
  end

  def choose(proposal, confirm: false)
    patch campaign_collective_purpose_selection_url(@campaign), params: {
      confirm: confirm.to_s,
      collective_purpose_selection: { collective_purpose_proposal_id: proposal&.id }
    }
  end
end
