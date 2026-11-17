require "test_helper"

class CampaignsControllerTest < ActionDispatch::IntegrationTest
  test "new campaign presents named creation form" do
    sign_in_as(users(:one))
    get new_campaign_url
    assert_response :success
    assert_select "input[name='campaign[name]'][required]", count: 1
    assert_select "button[type=submit]", text: /Continuar para equipamentos/
  end

  test "master chooses extras before the first invitation" do
    sign_in_as(users(:one))
    post campaigns_path, params: { campaign: { name: "Nova mesa", creation_token: SecureRandom.uuid } }
    campaign = Campaign.find_by!(name: "Nova mesa")
    assert_redirected_to edit_campaign_initial_equipment_rules_path(campaign)
    assert_not campaign.initial_equipment_rules_configured?

    get campaign_path(campaign)
    assert_select "[data-equipment-setup-required] a[href=?]", edit_campaign_initial_equipment_rules_path(campaign), count: 1
    assert_select "form[action=?]", campaign_campaign_invitations_path(campaign), count: 0
    assert_no_difference "CampaignInvitation.count" do
      post campaign_campaign_invitations_path(campaign)
    end
    assert_redirected_to edit_campaign_initial_equipment_rules_path(campaign)

    patch campaign_initial_equipment_rules_path(campaign), params: { campaign: {
      initial_equipment_extras_allowed: false, initial_equipment_scarcity_limit: ""
    } }
    assert_redirected_to campaign_path(campaign)
    assert campaign.reload.initial_equipment_rules_configured?
    assert_not campaign.initial_equipment_extras_allowed?
    get campaign_path(campaign)
    assert_select "form[action=?]", campaign_campaign_invitations_path(campaign), count: 1
    assert_difference "CampaignInvitation.count", 1 do
      post campaign_campaign_invitations_path(campaign)
    end
  end

  test "replayed creation uses one campaign and preserves the original result" do
    sign_in_as(users(:one))
    get new_campaign_path
    token = response.parsed_body.at_css("input[name='campaign[creation_token]']")["value"]
    assert_match(/\A[0-9a-f-]{36}\z/, token)
    assert_difference [ "Campaign.count", "CampaignMembership.count" ], 1 do
      2.times { post campaigns_path, params: { campaign: { name: "Uma mesa", creation_token: token } } }
    end
    campaign = Campaign.find_by!(creation_token: token)
    assert_redirected_to edit_campaign_initial_equipment_rules_path(campaign)
    post campaigns_path, params: { campaign: { name: "Outro nome", creation_token: token } }
    assert_redirected_to edit_campaign_initial_equipment_rules_path(campaign)
    assert_equal "Uma mesa", campaign.reload.name
    assert_equal 1, campaign.campaign_memberships.count
    assert_difference "Campaign.count", 1 do
      post campaigns_path, params: { campaign: { name: "Uma mesa", creation_token: SecureRandom.uuid } }
    end
  end

  test "invalid creation can be corrected with the same token" do
    sign_in_as(users(:one))
    token = SecureRandom.uuid
    post campaigns_path, params: { campaign: { name: "", creation_token: token } }
    assert_response :unprocessable_entity
    assert_select "input[name='campaign[creation_token]'][value=?]", token
    assert_difference "Campaign.count", 1 do
      post campaigns_path, params: { campaign: { name: "Corrigida", creation_token: token } }
    end
  end

  test "another account cannot reuse a creation token or cause a server error" do
    token = SecureRandom.uuid
    original = Campaign.create!(name: "Mesa privada", creation_token: token)
    original.campaign_memberships.create!(user: users(:two), role: :master)
    sign_in_as(users(:one))
    assert_no_difference [ "Campaign.count", "CampaignMembership.count" ] do
      post campaigns_path, params: { campaign: { name: "Outra mesa", creation_token: token } }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert]", text: /formulário já foi utilizado/
    fresh_token = response.parsed_body.at_css("input[name='campaign[creation_token]']")["value"]
    assert_not_equal token, fresh_token
    assert_difference "Campaign.count", 1 do
      post campaigns_path, params: { campaign: { name: "Outra mesa", creation_token: fresh_token } }
    end
    assert_equal "Mesa privada", original.reload.name
  end

  test "should create campaign" do
    user = User.take
    sign_in_as(user)

    assert_difference(
      [ "Campaign.count", "CampaignMembership.count" ],
      1
    ) do
      post campaigns_url, params: {
        campaign: {
          name: "Mesa Teste"
        }
      }
      campaign = Campaign.last
      membership = campaign.campaign_memberships.find_by(user: user)

      assert_equal user, membership.user
      assert_equal "master", membership.role
    end

    assert_no_difference("Campaign.count") do
      post campaigns_url, params: {
        campaign: {
          name: ""
        }
      }

      assert_response :unprocessable_entity
    end
  end

  test "player should not start campaign" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa que jogador não pode iniciar"
    )

    CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    sign_in_as(user)

    patch start_campaign_url(campaign)

    campaign.reload

    assert_redirected_to campaign_url(campaign)
    assert_equal "Apenas o mestre pode iniciar a campanha", flash[:alert]
    assert campaign.character_creation?
  end

  test "master should not start campaign while players are not ready" do
    master = users(:one)
    player = users(:two)

    campaign = Campaign.create!(
      name: "Mesa com jogador pendente"
    )

    CampaignMembership.create!(
      user: master,
      campaign: campaign,
      role: :master
    )

    CampaignMembership.create!(
      user: player,
      campaign: campaign,
      role: :player
    )

    sign_in_as(master)

    patch start_campaign_url(campaign)

    campaign.reload

    assert_redirected_to campaign_url(campaign)
    assert_equal "Nem todos os jogadores estão prontos", flash[:alert]
    assert campaign.character_creation?
  end

  test "master should start campaign when all players are ready" do
    master = users(:one)
    player = users(:two)

    campaign = Campaign.create!(
      name: "Mesa pronta para iniciar"
    )

    CampaignMembership.create!(
      user: master,
      campaign: campaign,
      role: :master
    )

    player_membership = CampaignMembership.create!(
      user: player,
      campaign: campaign,
      role: :player
    )

    player_membership.create_character_sheet!(
      name: "Personagem pronto",
      age: 30,
      initial_equipment_package: "sobrevivente", generation: "pre_collapse",
      significant_event: "Evento importante",
      occupation: "Mecânico",

      influence: 2,
      perception: 2,
      potency: 2,
      reaction: 1,
      resolution: 1,
      sagacity: 1,

      biology: 2,
      erudition: 2,
      engineering: 1,
      geography: 1,
      medicine: 1,
      security: 0,

      weapons: 0,
      athletics: 0,
      expression: 0,
      stealth: 0,
      manufacturing: 0,
      survival: 0,

      determination_level: 9,
      assimilation_level: 1,
      creation_completed: true,

      personal_purposes_attributes: {
        "0" => {
          description: "Encontrar minha família"
        },
        "1" => {
          description: "Proteger minha comunidade"
        }
      }
    )

    campaign.update!(collective_preparation_authorized_at: Time.current)
    master_membership = campaign.campaign_memberships.find_by!(user: master)
    master_membership.save_collective_draft(
      { collective_purpose_proposals_attributes: [ { description: "Reconstruir" } ] }, submit: true
    )
    player_membership.save_collective_draft(
      { collective_purpose_proposals_attributes: [ { description: "Explorar" } ] }, submit: true
    )
    sign_in_as(master)
    patch start_campaign_url(campaign)
    assert campaign.reload.character_creation?

    player_membership.save_collective_selection(
      master_membership.collective_purpose_proposals.first.id, confirm: true
    )

    sign_in_as(master)

    patch start_campaign_url(campaign)

    campaign.reload

    assert_redirected_to campaign_url(campaign)
    assert_equal "Campanha iniciada.", flash[:notice]
    assert campaign.in_progress?
  end

  test "master should not start campaign that is already in progress" do
    master = users(:one)

    campaign = Campaign.create!(
      name: "Mesa já iniciada",
      status: :in_progress
    )

    CampaignMembership.create!(
      user: master,
      campaign: campaign,
      role: :master
    )

    sign_in_as(master)

    patch start_campaign_url(campaign)

    campaign.reload

    assert_redirected_to campaign_url(campaign)
    assert_equal "A campanha já foi iniciada.", flash[:alert]
    assert campaign.in_progress?
  end

  test "campaign cards show the user's pending work" do
    campaign = Campaign.create!(name: "Mesa com pendência", status: :character_creation)
    campaign.campaign_memberships.create!(user: users(:one), role: :player)
    sign_in_as(users(:one))
    get campaigns_url
    assert_response :success
    assert_select ".campaign-card .ds-campaign-card__pending", text: /1 ficha a concluir/
  end
end
