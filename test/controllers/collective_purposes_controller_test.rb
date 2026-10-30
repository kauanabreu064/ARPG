require "test_helper"

class CollectivePurposesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @campaign.update!(status: :character_creation, collective_preparation_authorized_at: Time.current)
    @membership.collective_purpose_proposals.destroy_all
    @membership.character_sheet.update!(
      name: "Explorador", age: 30, initial_equipment_package: "sobrevivente", generation: :pre_collapse,
      significant_event: "O colapso", occupation: "Mecânico",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      personal_purposes_attributes: [ { description: "Encontrar abrigo" } ],
      creation_completed: true
    )
    sign_in_as(@membership.user)
  end

  test "shows one field and saves a partial draft" do
    get edit_campaign_collective_purposes_url(@campaign)
    assert_response :success
    assert_select "textarea", count: 1

    assert_difference("CollectivePurposeProposal.count", 1) do
      save_draft([ { description: "Reconstruir o abrigo" } ])
    end
    assert_redirected_to edit_campaign_collective_purposes_url(@campaign)
    follow_redirect!
    assert_select "textarea", count: 1
    assert_select "textarea", text: "Reconstruir o abrigo"
    assert @campaign.reload.character_creation?
  end

  test "updates existing proposals without duplication" do
    proposal = @membership.collective_purpose_proposals.create!(description: "Primeira")
    save_draft([ { id: proposal.id, description: "Revisada" } ])
    assert_redirected_to edit_campaign_collective_purposes_url(@campaign)
    assert_equal "Revisada", proposal.reload.description
    assert_equal 1, @membership.collective_purpose_proposals.count
  end

  test "rejects a second proposal atomically and retains entered text" do
    assert_no_difference("CollectivePurposeProposal.count") do
      save_draft([ { description: "Uma" }, { description: "Duas" } ])
    end
    assert_response :unprocessable_entity
    assert_select "textarea", text: "Duas"
  end

  test "cannot edit another player's proposal" do
    other = collective_purpose_proposals(:two)
    save_draft([ { id: other.id, description: "Alterada" } ])
    assert_response :not_found
    assert_equal "MyText", other.reload.description
  end

  test "master without a sheet can submit a proposal" do
    other = @campaign.campaign_memberships.create!(user: users(:two), role: :player)
    other.create_character_sheet!(name: "Outra ficha").update_columns(creation_completed: true)
    @membership.character_sheet.destroy!
    @membership.update!(role: :master)
    save_draft([ { description: "Reconstruir a comunidade" } ], submit: true)
    assert_redirected_to edit_campaign_collective_purposes_url(@campaign)
    assert @membership.reload.collective_proposals_submitted_at?
  end

  test "saving a proposal does not submit it" do
    save_draft([ { description: "Abrigo" } ])
    assert_nil @membership.reload.collective_proposals_submitted_at
  end

  test "submission requires a proposal" do
    save_draft([ { description: " " } ], submit: true)
    assert_response :unprocessable_entity
    assert_nil @membership.reload.collective_proposals_submitted_at
    assert_select "button", text: "Confirmar envio"
  end

  test "submitted proposal is displayed but cannot be edited or removed" do
    save_draft([ { description: "Abrigo" } ], submit: true)
    assert_redirected_to edit_campaign_collective_purposes_url(@campaign)
    proposal = @membership.reload.collective_purpose_proposals.first!
    submitted_at = @membership.reload.collective_proposals_submitted_at
    assert_not_nil submitted_at
    follow_redirect!
    assert_select "textarea", count: 0
    assert_select "p", text: "Abrigo"

    save_draft([ { id: proposal.id, description: "Alterada", _destroy: "1" } ], submit: true)
    assert_response :unprocessable_entity
    assert_equal "Abrigo", proposal.reload.description
    assert_equal submitted_at, @membership.reload.collective_proposals_submitted_at
  end

  test "cannot access another campaign" do
    get edit_campaign_collective_purposes_url(campaigns(:two))
    assert_response :not_found
  end

  test "cannot edit proposals after campaign starts" do
    @campaign.in_progress!
    assert_no_difference("CollectivePurposeProposal.count") do
      save_draft([ { description: "Proposta" } ])
    end
    assert_redirected_to campaign_url(@campaign)
  end

  test "completed sheet unlocks the campaign link" do
    get campaign_url(@campaign)
    assert_select "a[href=?]", edit_campaign_collective_purposes_path(@campaign), count: 1
  end

  test "draft sheet blocks the link and direct requests" do
    @membership.character_sheet.update!(creation_completed: false)
    assert_proposals_locked
  end

  test "missing sheet blocks the link and direct requests" do
    @membership.character_sheet.destroy!
    assert_proposals_locked
  end

  private

  def assert_proposals_locked
    get campaign_url(@campaign)
    assert_select "a[href=?]", edit_campaign_collective_purposes_path(@campaign), count: 0

    get edit_campaign_collective_purposes_url(@campaign)
    assert_redirected_to campaign_url(@campaign)

    assert_no_difference("CollectivePurposeProposal.count") do
      save_draft([ { description: "Ainda não permitido" } ])
    end
    assert_redirected_to campaign_url(@campaign)
  end

  def save_draft(proposals, submit: false)
    patch campaign_collective_purposes_url(@campaign), params: {
      submit_proposal: submit.to_s,
      campaign_membership: { collective_purpose_proposals_attributes: proposals }
    }
  end
end
