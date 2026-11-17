require "test_helper"

class CampaignWorkspaceTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = Campaign.create!(name: "Mesa em preparação")
    @campaign.update!(initial_equipment_rules_confirmed_at: Time.current)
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
    assert_select ".workspace-shortcuts", count: 0
    assert_select ".workspace-management", count: 0
    assert_select ".workspace-members .workspace-member", count: 0
    assert_select "button", text: /Gerar convite/
    @campaign.campaign_memberships.create!(user: users(:two), role: :player)
    get campaign_url(@campaign)
    assert_select ".workspace-members .workspace-member", count: 1
    assert_select ".workspace-member small", text: /Ainda não criou a ficha/
    assert_select ".master-view-sheet", count: 0
    assert_select ".workspace-management"
    assert_select ".master-tool-grid a", count: 3
    assert_select ".master-preparation-tools", count: 0
    assert_select ".master-settings #initial-equipment-rules", count: 1
    assert_select ".master-settings #late-arrivals", count: 1
    assert_select "main a[href=?]", campaign_master_screen_path(@campaign), count: 1
  end
  test "master sees only unused invitation link and player never sees it" do
    @member.update!(role: :master)
    invitation = @campaign.campaign_invitations.create!
    get campaign_url(@campaign)
    assert_select "input[data-invitation-url][readonly]", count: 1
    assert_select "button[data-copy-invitation]", count: 1
    get campaign_url(@campaign)
    assert_select "input[data-invitation-url]", count: 1
    invitation.update!(used_at: Time.current)
    get campaign_url(@campaign)
    assert_select "input[data-invitation-url]", count: 0
    @campaign.campaign_invitations.create!
    @member.update!(role: :player)
    get campaign_url(@campaign)
    assert_select "input[data-invitation-url], button[data-copy-invitation]", count: 0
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

  test "master starts collective event only after every individual sheet is complete" do
    @member.update!(role: :master)
    player = @campaign.campaign_memberships.create!(user: users(:two), role: :player)
    get campaign_url(@campaign)
    assert_select "button[data-start-collective-event]", count: 0
    player.create_character_sheet!(name: "Lia").update_columns(creation_completed: true)
    get campaign_url(@campaign)
    assert_select "button[data-start-collective-event]", text: "Iniciar propósitos coletivos", count: 1
    assert_nil @campaign.reload.collective_preparation_authorized_at
    patch authorize_collective_preparation_campaign_url(@campaign)
    assert @campaign.reload.collective_preparation_authorized_at
    follow_redirect!
    assert_select "button[data-start-collective-event]", count: 0
    assert_select "a[href=?]", edit_campaign_collective_purposes_path(@campaign), text: "Enviar sua proposta →"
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

  test "campaign tabs follow the role and mark the current area" do
    master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    sign_in_as(master.user)
    @campaign.in_progress!
    get campaign_camp_url(@campaign)
    assert_select ".ds-subnav a[aria-current=page]", text: "Acampamento"
    %w[Mesa Acampamento Propósitos Assimilação Equipamentos XP Escudo].each { |label| assert_select ".ds-subnav a", text: label }
    sign_in_as(@member.user)
    get campaign_url(@campaign)
    assert_select ".ds-subnav a[aria-current=page]", text: "Mesa"
    assert_select ".ds-subnav a", text: "XP", count: 0
    assert_select ".ds-subnav a", text: "Equipamentos", count: 0
  end

  test "next action line points the master to pending work and the player to the sheet" do
    master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    sign_in_as(@member.user)
    get campaign_url(@campaign)
    assert_select ".ds-next .ds-next__link", text: /Criar ficha/
    @campaign.in_progress!
    sign_in_as(master.user)
    get campaign_url(@campaign)
    assert_select ".ds-next", count: 0
  end
end
