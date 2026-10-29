require "test_helper"

class InitialEquipmentPackageTest < ActiveSupport::TestCase
  test "all nine packages can be persisted without affecting experience" do
    sheet = character_sheets(:one)
    assert_equal 9, InitialEquipmentPackage::CATALOG.size
    InitialEquipmentPackage::CATALOG.each do |key, package|
      sheet.update!(initial_equipment_package: key)
      assert_equal package, sheet.reload.equipment_package
      assert_equal 7, sheet.experience_points
      assert package["items"].present?
    end
  end

  test "draft permits no package but rejects unknown packages" do
    sheet = character_sheets(:one)
    assert sheet.valid?
    sheet.initial_equipment_package = "inventado"
    assert_not sheet.valid?
    assert sheet.errors[:initial_equipment_package].present?
  end

  test "completion requires package but historical completed sheets remain valid" do
    sheet = character_sheets(:one)
    sheet.assign_attributes(creation_completed: true)
    assert_not sheet.valid?
    assert sheet.errors[:initial_equipment_package].present?
    # Simulates a completed row that existed before the nullable package column.
    sheet.reload.update_columns(creation_completed: true)
    assert sheet.reload.update(health_points: 1)
    assert_nil sheet.equipment_package
  end
end
