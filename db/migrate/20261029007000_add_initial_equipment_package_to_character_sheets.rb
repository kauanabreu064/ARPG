class AddInitialEquipmentPackageToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :initial_equipment_package, :string
  end
end
