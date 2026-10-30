require "test_helper"

class CharacterSheetAutosaveTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = Campaign.create!(name: "Criação por etapas")
    @member = @campaign.campaign_memberships.create!(user: users(:one), role: :player)
    sign_in_as(users(:one))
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
end
