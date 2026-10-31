require "test_helper"

class CampaignWorkspaceTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = Campaign.create!(name: "Mesa em preparação")
    @member = @campaign.campaign_memberships.create!(user: users(:one), role: :player)
    sign_in_as(users(:one))
  end

  test "new player sees creation and participants without campaign tools" do
    get campaign_url(@campaign)
    assert_response :success
    assert_select "a", text: "Criar ficha"
    assert_select ".workspace-member", count: 1
    assert_select ".workspace-shortcuts, .workspace-purpose, .workspace-management", count: 0
  end

  test "draft player can continue creation while tools remain hidden" do
    @member.create_character_sheet!(name: "Lia")
    get campaign_url(@campaign)
    assert_select "a", text: "Continuar criação"
    assert_select ".workspace-shortcuts, .workspace-management", count: 0
  end

  test "master keeps access without needing a player sheet" do
    @member.update!(role: :master)
    get campaign_url(@campaign)
    assert_select ".workspace-shortcuts"
    assert_select ".workspace-management"
    assert_select "button", text: "Gerar convite"
  end
  test "completed player waits for other sheets without seeing campaign tools" do
    sheet = @member.create_character_sheet!(name: "Lia")
    sheet.update_columns(creation_completed: true)
    @campaign.campaign_memberships.create!(user: users(:two), role: :player)
    get campaign_url(@campaign)
    assert_select "a", text: "Consultar ficha"
    assert_select ".sheet-complete-status", text: "✓ Ficha concluída"
    assert_match "Aguarde todos criarem suas fichas", response.body
    assert_select ".workspace-shortcuts, .workspace-management, .workspace-purpose", count: 0
  end

  test "collective preparation requires completed sheets and master authorization" do
    sheet = @member.create_character_sheet!(name: "Lia")
    sheet.update_columns(creation_completed: true)
    get campaign_url(@campaign)
    assert_select ".workspace-purpose", count: 0
    assert_not @member.collective_purposes_available?
    @campaign.update!(collective_preparation_authorized_at: Time.current)
    get campaign_url(@campaign)
    assert_select ".workspace-purpose", count: 0
    assert_select ".workspace-character a", text: "Propósito coletivo"
    assert_select "a", text: "Consultar ficha", count: 0
    assert_select ".workspace-shortcuts, .workspace-management", count: 0
  end

  test "only master can authorize and only after every sheet is completed" do
    patch authorize_collective_preparation_campaign_url(@campaign)
    assert_response :not_found
    master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    sign_in_as(master.user)
    patch authorize_collective_preparation_campaign_url(@campaign)
    assert_nil @campaign.reload.collective_preparation_authorized_at
    sheet = @member.create_character_sheet!(name: "Lia")
    sheet.update_columns(creation_completed: true)
    patch authorize_collective_preparation_campaign_url(@campaign)
    assert_redirected_to campaign_path(@campaign)
    assert_not_nil @campaign.reload.collective_preparation_authorized_at
  end
  test "running and finished player workspace contains only sheet access and participants" do
    sheet = @member.create_character_sheet!(name: "Lia")
    sheet.update_columns(creation_completed: true)
    %w[in_progress finished].each do |status|
      @campaign.update!(status: status)
      get campaign_url(@campaign)
      assert_response :success
      assert_select "h1", text: @campaign.name
      assert_select ".workspace-status", text: status == "in_progress" ? "Em andamento" : "Finalizada"
      assert_select ".workspace-character a[href=?]", campaign_character_sheet_path(@campaign)
      assert_select ".workspace-member", count: 1
      assert_select ".workspace-shortcuts, .workspace-management", count: 0
      assert_select "a[href=?]", campaign_equipment_proposals_path(@campaign), count: 0
    end
  end
end
