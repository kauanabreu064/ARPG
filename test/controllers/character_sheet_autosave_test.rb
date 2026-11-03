require "test_helper"

class CharacterSheetAutosaveTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = Campaign.create!(name: "Criação por etapas")
    @member = @campaign.campaign_memberships.create!(user: users(:one), role: :player)
    sign_in_as(users(:one))
  end

  test "invalid generation returns validation feedback instead of a server error" do
    assert_no_difference "CharacterSheet.count" do
      post campaign_character_sheet_url(@campaign), params: { character_sheet: { name: "Lia", generation: "invalid" } }, as: :json
    end
    assert_response :unprocessable_entity
    assert response.parsed_body.fetch("errors").any?
  end

  test "creation begins with identity purposes and instincts in book order" do
    get new_campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "[data-creation-step]" do |steps|
      assert_equal [ "Identidade", "Propósitos", "Instintos" ], steps.first(3).map { |step| step["data-creation-step"] }
    end
    assert_select '[data-creation-step="Instintos"] .instinct-card', count: 6
    assert_select '[data-creation-step="Instintos"] .instinct-markers button', count: 30
    assert_select '[data-creation-step="Instintos"] .instinct-markers button[disabled]', count: 12
    assert_select ".instinct-popover", count: 18
    assert_select "[data-aptitude-value]", count: 12
    assert_select ".aptitude-card button[disabled]", count: 36
  end

  test "first save creates a draft and subsequent save updates purposes without duplication" do
    post campaign_character_sheet_url(@campaign), params: { character_sheet: {
      name: "Lia", personal_purposes_attributes: [ { description: "Abrigo" } ]
    } }, as: :json
    assert_response :success
    saved = response.parsed_body
    assert_equal 1, @member.reload.character_sheet.personal_purposes.count
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: saved.fetch("revision"),
      character_sheet: { occupation: "Mecânica", personal_purposes_attributes: [
        { id: saved.fetch("purposes").first.fetch("id"), description: "Abrigo seguro" }
      ] }
    }, as: :json
    assert_response :success
    sheet = @member.reload.character_sheet
    assert_equal "Mecânica", sheet.occupation
    assert_equal [ "Abrigo seguro" ], sheet.personal_purposes.pluck(:description)
    assert_not sheet.creation_completed?
  end

  test "stale save cannot overwrite another tab and invalid save reports errors" do
    sheet = @member.create_character_sheet!(name: "Lia")
    revision = sheet.draft_revision
    sheet.update!(occupation: "Exploradora")
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: revision, character_sheet: { occupation: "Outra" }
    }, as: :json
    assert_response :conflict
    assert_equal "Exploradora", sheet.reload.occupation
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: sheet.draft_revision, character_sheet: { potency: "" }
    }, as: :json
    assert_response :unprocessable_entity
    assert response.parsed_body.fetch("errors").any?
    assert_equal 1, sheet.reload.potency
  end
  test "existing purpose may be cleared and rewritten in a draft" do
    sheet = @member.create_character_sheet!(name: "Lia", personal_purposes_attributes: [ { description: "Abrigo" } ])
    purpose = sheet.personal_purposes.sole
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: sheet.draft_revision,
      character_sheet: { personal_purposes_attributes: [ { id: purpose.id, description: "" } ] }
    }, as: :json
    assert_response :success
    assert_empty purpose.reload.description
    sheet.reload.creation_completed = true
    assert_not sheet.valid?
    assert_includes sheet.errors.full_messages.join(" "), "A ficha deve possuir exatamente 2 propósitos pessoais"
    assert_not_includes sheet.errors.full_messages.join(" "), "Personal purposes description can't be blank"
  end
  test "missing purpose identity is recovered without duplicating multiline purposes" do
    sheet = @member.create_character_sheet!(name: "Lia", personal_purposes_attributes: [
      { description: "Proteger o grupo" }, { description: "Encontrar minha mãe\r\n" }
    ])
    first, second = sheet.personal_purposes.to_a
    assert_no_difference("PersonalPurpose.count") do
      patch campaign_character_sheet_url(@campaign), params: {
        draft_revision: sheet.draft_revision,
        character_sheet: { personal_purposes_attributes: [
          { id: first.id, description: first.description }, { description: "Encontrar minha mãe\n" }
        ] }
      }, as: :json
    end
    assert_response :success
    assert_equal [ first.id, second.id ], response.parsed_body.fetch("purposes").map { |purpose| purpose.fetch("id") }
  end

  test "failed save returns persisted revision and allows correction without reload" do
    sheet = @member.create_character_sheet!(name: "Lia", personal_purposes_attributes: [ { description: "Abrigo" } ])
    revision = sheet.draft_revision
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: revision, character_sheet: { name: "Outro nome", potency: "" }
    }, as: :json
    assert_response :unprocessable_entity
    assert_equal revision, response.parsed_body.fetch("revision")
    assert response.parsed_body.fetch("errors").any?
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: response.parsed_body.fetch("revision"), character_sheet: { name: "Outro nome", potency: 2 }
    }, as: :json
    assert_response :success
    assert_equal "Outro nome", sheet.reload.name
  end

  test "a new purpose with the same text as an identified purpose remains distinct" do
    sheet = @member.create_character_sheet!(name: "Lia", personal_purposes_attributes: [ { description: "Abrigo" } ])
    first = sheet.personal_purposes.sole
    assert_difference("PersonalPurpose.count", 1) do
      patch campaign_character_sheet_url(@campaign), params: {
        draft_revision: sheet.draft_revision,
        character_sheet: { personal_purposes_attributes: [ { id: first.id, description: "Abrigo" }, { description: "Abrigo" } ] }
      }, as: :json
    end
    assert_response :success
  end
  test "draft revision stays valid after updating one of two purposes" do
    sheet = @member.create_character_sheet!(name: "Lia", personal_purposes_attributes: [
      { description: "Abrigo" }, { description: "Família" }
    ])
    first = sheet.personal_purposes.first
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: sheet.draft_revision,
      character_sheet: { personal_purposes_attributes: [ { id: first.id, description: "Abrigo seguro" } ] }
    }, as: :json
    assert_response :success
    saved_revision = response.parsed_body.fetch("revision")
    assert_equal sheet.reload.draft_revision, saved_revision
    patch campaign_character_sheet_url(@campaign), params: {
      draft_revision: saved_revision, character_sheet: { occupation: "Mecânica" }
    }, as: :json
    assert_response :success
  end
end
