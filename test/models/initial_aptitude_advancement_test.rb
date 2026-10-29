require "test_helper"

class InitialAptitudeAdvancementTest < ActiveSupport::TestCase
  setup { @sheet = character_sheets(:one) }

  test "charges each new level and leaves base distribution unchanged" do
    @sheet.update!(biology: 2, initial_aptitude_upgrades: { biology: 1 })
    assert_equal 6, @sheet.aptitude_upgrades_cost
    assert_equal 3, @sheet.aptitude_value(:biology)
    assert_equal 2, @sheet.biology
    assert_equal 1, @sheet.experience_points
    @sheet.update!(name: "Rascunho")
    assert_equal 1, @sheet.reload.experience_points
    @sheet.update!(biology: 0, initial_aptitude_upgrades: { biology: 2 })
    assert_equal 6, @sheet.aptitude_upgrades_cost
    assert_equal 2, @sheet.aptitude_value(:biology)
    @sheet.update!(initial_aptitude_upgrades: {})
    assert_equal 7, @sheet.experience_points
  end

  test "traits and multiple skills share the same budget" do
    @sheet.assign_attributes(characteristic_keys: %w[piloto], initial_aptitude_upgrades: { biology: 2 })
    assert @sheet.save
    assert_equal 0, @sheet.experience_points
    @sheet.initial_aptitude_upgrades = { biology: 2, medicine: 1 }
    assert_not @sheet.save
    assert_equal 0, @sheet.reload.experience_points
  end

  test "effective values satisfy characteristic requirements" do
    @sheet.assign_attributes(characteristic_keys: %w[orientacao], geography: 1,
      initial_aptitude_upgrades: { geography: 1 })
    assert @sheet.save
    assert_equal 0, @sheet.experience_points
    @sheet.initial_aptitude_upgrades = {}
    assert_not @sheet.valid?
  end

  test "rejects invalid shapes keys fractional negative and excessive levels" do
    [ nil, [], { potency: 1 }, { invented: 1 }, { biology: -1 },
      { biology: 1.5 }, { biology: "1.5" }, { biology: "999999999" }, { biology: 6 } ].each do |value|
      @sheet.initial_aptitude_upgrades = value
      assert_not @sheet.valid?, value.inspect
      assert @sheet.errors[:initial_aptitude_upgrades].present?
    end
  end

  test "cannot exceed permanent level five even outside creation" do
    @sheet.assign_attributes(biology: 5, creation_completed: true, initial_aptitude_upgrades: { biology: 1 })
    assert_not @sheet.valid?
    assert @sheet.errors[:initial_aptitude_upgrades].present?
  end

  test "completion validates base seven points then preserves upgraded values and experience" do
    @sheet.assign_attributes(name: "Lia", age: 30, initial_equipment_package: "sobrevivente", generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      creation_completed: true, initial_aptitude_upgrades: { biology: 1 })
    @sheet.personal_purposes.build(description: "Abrigo")
    assert @sheet.save
    assert_equal 3, @sheet.reload.aptitude_value(:biology)
    assert_equal 1, @sheet.experience_points
    @sheet.update!(health_points: 1)
    assert_equal 1, @sheet.reload.experience_points
  end
end
