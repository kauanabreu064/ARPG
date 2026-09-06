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
end
