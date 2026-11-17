require "test_helper"

class CharacterCreationIssuesTest < ActiveSupport::TestCase
  def incomplete_sheet
    sheet = character_sheets(:one)
    sheet.assign_attributes(name: "", occupation: "", significant_event: "", initial_equipment_package: nil, creation_completed: true)
    sheet.valid?
    sheet
  end

  test "groups pending items by wizard step in wizard order" do
    steps = CharacterCreationIssues.grouped(incomplete_sheet).map(&:first)

    assert_includes steps, "Identidade"
    assert_includes steps, "Equipamentos"
    assert_equal steps.sort_by { |step| CharacterCreationIssues::STEPS.index(step) }, steps
  end

  test "translates blank errors to Portuguese and keeps the field for highlighting" do
    issues = CharacterCreationIssues.for(incomplete_sheet)
    name = issues.find { |issue| issue.field == "name" }

    assert_equal "Identidade", name.step
    assert_equal "Nome: preencha este campo.", name.message
    assert_equal "blank", name.kind
    assert issues.none? { |issue| issue.message.match?(/can't be blank|is not included|must be/i) }
  end

  test "sorts custom base rules into the right step" do
    sheet = character_sheets(:one)
    sheet.errors.add(:base, "Os Instintos devem somar 9")
    sheet.errors.add(:base, "Determinação e Assimilação devem somar 10")
    sheet.errors.add(:base, "Características e melhorias devem respeitar os 7 pontos de experiência iniciais.")
    sheet.errors.add(:base, "Escolha no máximo três equipamentos extras.")
    sheet.errors.add(:base, "A ficha deve possuir exatamente 2 propósitos pessoais")

    steps = CharacterCreationIssues.for(sheet).map(&:step)

    assert_equal [ "Instintos", "Cabo de Guerra", "Investimentos", "Equipamentos", "Propósitos" ], steps
  end

  test "does not duplicate identical pending items" do
    sheet = character_sheets(:one)
    2.times { sheet.errors.add(:base, "Os Instintos devem somar 9") }

    assert_equal 1, CharacterCreationIssues.for(sheet).size
  end
end
