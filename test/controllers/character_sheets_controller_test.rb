require "test_helper"

class CharacterSheetsControllerTest < ActionDispatch::IntegrationTest
  test "player should get new character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para criação de ficha"
    )

    CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    sign_in_as(user)

    get new_campaign_character_sheet_url(campaign)

    assert_response :success
  end
  test "player should create character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para criar ficha"
    )

    CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    sign_in_as(user)

    assert_difference("CharacterSheet.count", 1) do
      post campaign_character_sheet_url(campaign), params: {
        character_sheet: {
          name: "Personagem Teste"
        }
      }
    end

    membership = campaign.campaign_memberships.find_by(user: user)
    character_sheet = membership.character_sheet

    assert_equal "Personagem Teste", character_sheet.name
    assert_equal membership, character_sheet.campaign_membership
  end

  test "player should not create second character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa com ficha existente"
    )

    membership = CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    membership.create_character_sheet!(
      name: "Primeira ficha"
    )

    sign_in_as(user)

    assert_no_difference("CharacterSheet.count") do
      post campaign_character_sheet_url(campaign), params: {
        character_sheet: {
          name: "Segunda ficha"
        }
      }
    end

    assert_redirected_to campaign_url(campaign)
    assert_equal "Você já possui uma ficha nesta mesa.", flash[:alert]
  end

  test "master should not create character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa do mestre"
    )

    CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :master
    )

    sign_in_as(user)

    assert_no_difference("CharacterSheet.count") do
      post campaign_character_sheet_url(campaign), params: {
        character_sheet: {
          name: "Ficha do Mestre"
        }
      }
    end

    assert_redirected_to campaign_url(campaign)
    assert_equal "Apenas jogadores podem criar uma ficha.", flash[:alert]
  end
  test "player should update character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para editar ficha"
    )

    membership = CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    character_sheet = membership.create_character_sheet!(
      name: "Nome Antigo"
    )

    sign_in_as(user)

    patch campaign_character_sheet_url(campaign), params: {
      character_sheet: {
        name: "Nome Novo"
      }
    }

    character_sheet.reload

    assert_equal "Nome Novo", character_sheet.name
  end
  test "master should not edit character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa do mestre"
    )

    CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :master
    )

    sign_in_as(user)

    get edit_campaign_character_sheet_url(campaign)

    assert_redirected_to campaign_url(campaign)
    assert_equal "Apenas jogadores podem editar uma ficha.", flash[:alert]
  end

  test "player without character sheet should not edit" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa sem ficha"
    )

    CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    sign_in_as(user)

    get edit_campaign_character_sheet_url(campaign)

    assert_redirected_to campaign_url(campaign)
    assert_equal "Você ainda não possui uma ficha nesta mesa.", flash[:alert]
  end

  test "player can complete character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para concluir ficha"
    )

    membership = CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    character_sheet = membership.create_character_sheet!(
      name: "Ficha incompleta"
    )

    sign_in_as(user)

    patch campaign_character_sheet_url(campaign), params: {
      complete: "true",
      character_sheet: {
        name: "Personagem Teste",
        age: 30,
        initial_equipment_package: "sobrevivente", generation: "pre_collapse",
        significant_event: "Um evento importante",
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

        personal_purposes_attributes: {
          "0" => {
            description: "Encontrar minha família"
          },
          "1" => {
            description: "Descobrir a verdade sobre o passado"
          }
        }
      }
    }

    character_sheet.reload

    assert character_sheet.creation_completed?
    assert_equal character_sheet.maximum_health, character_sheet.health_points
    assert_equal 9, character_sheet.determination_points
    assert_equal 1, character_sheet.assimilation_points
  end

    test "player should not complete character sheet with only one personal purpose" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para concluir ficha"
    )

    membership = CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    character_sheet = membership.create_character_sheet!(
      name: "Ficha incompleta"
    )

    sign_in_as(user)

    patch campaign_character_sheet_url(campaign), params: {
      complete: "true",
      character_sheet: {
        name: "Personagem Teste",
        age: 30,
        initial_equipment_package: "sobrevivente", generation: "pre_collapse",
        significant_event: "Um evento importante",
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

        personal_purposes_attributes: {
          "0" => {
            description: "Encontrar minha família"
          }
       }
      }
    }

    character_sheet.reload

    assert_not character_sheet.creation_completed?
    assert_response :unprocessable_entity
  end

  test "player should not complete invalid character sheet" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para concluir ficha"
    )

    membership = CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    character_sheet = membership.create_character_sheet!(
      name: "Ficha incompleta"
    )
    sign_in_as(user)

    patch campaign_character_sheet_url(campaign), params: {
      complete: "true",
      character_sheet: {
        name: "Personagem Teste",
        age: 30,
        initial_equipment_package: "sobrevivente", generation: "pre_collapse",
        significant_event: "Um evento importante",
        occupation: "Mecânico",

        influence: 1,
        perception: 1,
        potency: 1,
        reaction: 1,
        resolution: 1,
        sagacity: 1,

        biology: 1,
        erudition: 1,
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
        assimilation_level: 1
      }
    }
    character_sheet.reload

    assert_not character_sheet.creation_completed?
    assert_response :unprocessable_entity
  end

    test "player should not complete character sheet with invalid aptitudes total" do
    user = users(:one)

    campaign = Campaign.create!(
      name: "Mesa para concluir ficha"
    )

    membership = CampaignMembership.create!(
      user: user,
      campaign: campaign,
      role: :player
    )

    character_sheet = membership.create_character_sheet!(
      name: "Ficha incompleta"
    )
    sign_in_as(user)

    patch campaign_character_sheet_url(campaign), params: {
      complete: "true",
      character_sheet: {
        name: "Personagem Teste",
        age: 30,
        initial_equipment_package: "sobrevivente", generation: "pre_collapse",
        significant_event: "Um evento importante",
        occupation: "Mecânico",

        influence: 1,
        perception: 1,
        potency: 1,
        reaction: 1,
        resolution: 1,
        sagacity: 1,

        biology: 1,
        erudition: 1,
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
        assimilation_level: 1
      }
    }
    character_sheet.reload

    assert_not character_sheet.creation_completed?
    assert_response :unprocessable_entity
  end
  test "blank numeric fields render validation errors without changing the sheet" do
    sheet = character_sheets(:one)
    sheet.campaign_membership.campaign.character_creation!
    sign_in_as(sheet.campaign_membership.user)
    original_potency = sheet.potency

    patch campaign_character_sheet_url(sheet.campaign_membership.campaign), params: {
      complete: "true",
      character_sheet: {
        potency: "", resolution: "", influence: "", biology: "",
        determination_level: "", assimilation_level: ""
      }
    }

    assert_response :unprocessable_entity
    assert_equal original_potency, sheet.reload.potency
    assert_not sheet.creation_completed?
  end

  test "completing with problems shows grouped pending items near the conclusion button" do
    sheet = character_sheets(:one)
    sheet.campaign_membership.campaign.character_creation!
    sign_in_as(sheet.campaign_membership.user)

    patch campaign_character_sheet_url(sheet.campaign_membership.campaign), params: {
      complete: "true",
      character_sheet: { name: "", occupation: "", significant_event: "", initial_equipment_package: "" }
    }

    assert_response :unprocessable_entity
    assert_select "[data-creation-issues]" do
      assert_select "button[data-issues-toggle]", text: "Ver pendências"
      assert_select ".creation-issues__panel[hidden]"
      assert_select "[data-issue-step='Identidade'] button[data-issue-goto='Identidade']"
      assert_select "[data-issue-step='Identidade'] li[data-issue-field='name']", text: "Nome: preencha este campo."
      assert_select "[data-issue-step='Equipamentos'] button[data-issue-goto='Equipamentos']"
    end
    assert_select "form[data-creation-wizard] [data-creation-issues] + .wizard-actions"
    assert_select "h2", text: "Corrija os erros abaixo:", count: 0
    assert_no_match(/can't be blank|translation missing/i, response.body)
    assert_select "input[name='character_sheet[name]']"
  end

  test "draft autosave returns the same Portuguese messages" do
    sheet = character_sheets(:one)
    sheet.campaign_membership.campaign.character_creation!
    sign_in_as(sheet.campaign_membership.user)

    patch campaign_character_sheet_url(sheet.campaign_membership.campaign, format: :json),
      params: { draft_revision: sheet.draft_revision, character_sheet: { age: "abc" } }

    body = JSON.parse(response.body)
    assert body["errors"].all? { |message| message.is_a?(String) }
    assert_no_match(/is not a number|can't be blank/i, body["errors"].join(" "))
  end

  test "after a failed completion the autosave keeps working with the saved revision" do
    sheet = character_sheets(:one)
    campaign = sheet.campaign_membership.campaign
    campaign.character_creation!
    sign_in_as(sheet.campaign_membership.user)

    patch campaign_character_sheet_url(campaign), params: {
      complete: "true", character_sheet: { name: "", occupation: "", significant_event: "", initial_equipment_package: "" }
    }
    assert_response :unprocessable_entity
    revision = css_select("form[data-creation-wizard]").first["data-revision"]
    assert_equal sheet.reload.draft_revision, revision

    patch campaign_character_sheet_url(campaign, format: :json),
      params: { draft_revision: revision, character_sheet: { occupation: "Mecânico" } }
    assert_response :success
    assert_equal "Mecânico", sheet.reload.occupation
  end
end
