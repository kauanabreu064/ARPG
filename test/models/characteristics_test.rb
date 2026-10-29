require "test_helper"

class CharacteristicsTest < ActiveSupport::TestCase
  setup { @sheet = character_sheets(:one) }

  test "charges costs once and refunds draft changes" do
    @sheet.update!(characteristic_keys: %w[cavaleiro frugal])
    assert_equal 4, @sheet.reload.experience_points
    @sheet.update!(name: "Rascunho")
    assert_equal 4, @sheet.reload.experience_points
    @sheet.update!(characteristic_keys: [])
    assert_equal 7, @sheet.reload.experience_points
  end

  test "rejects unknown duplicate and over budget traits" do
    [ %w[inventado], %w[piloto piloto], %w[cavaleiro piloto sono_leve frugal antecedente_marcante disciplinado] ].each do |keys|
      @sheet.characteristic_keys = keys
      assert_not @sheet.valid?
    end
  end

  test "AND requirements and alternative requirements use actual attributes" do
    @sheet.assign_attributes(characteristic_keys: %w[punhos_ferro], potency: 2, resolution: 1)
    assert_not @sheet.valid?
    @sheet.resolution = 2
    assert @sheet.valid?
    @sheet.assign_attributes(characteristic_keys: %w[dissimulado], influence: 2, stealth: 1, expression: 0)
    assert @sheet.valid?
    @sheet.stealth = 0
    assert_not @sheet.valid?
  end

  test "sense choice is mandatory and restricted" do
    @sheet.assign_attributes(characteristic_keys: %w[sentido_agucado], perception: 2)
    assert_not @sheet.valid?
    @sheet.keen_sense = "hearing"
    assert @sheet.valid?
    @sheet.keen_sense = "inventado"
    assert_not @sheet.valid?
  end

  test "advanced stage requires approval and changes levels only once" do
    prepare_completion
    @sheet.characteristic_keys = %w[estagio_avancado]
    assert_not @sheet.save
    assert_equal 9, @sheet.determination_level
    @sheet.advanced_stage_approved = true
    assert @sheet.save
    assert_equal 8, @sheet.reload.determination_level
    assert_equal 2, @sheet.assimilation_level
    assert_equal 8, @sheet.determination_points
    assert_equal 2, @sheet.assimilation_points
    assert_equal 6, @sheet.experience_points
    @sheet.update!(health_points: 1)
    assert_equal 2, @sheet.reload.assimilation_level
    assert_equal 6, @sheet.experience_points
  end

  private

  def prepare_completion
    @sheet.assign_attributes(name: "Lia", age: 30, initial_equipment_package: "sobrevivente", generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      creation_completed: true)
    @sheet.personal_purposes.build(description: "Abrigo")
  end
end
