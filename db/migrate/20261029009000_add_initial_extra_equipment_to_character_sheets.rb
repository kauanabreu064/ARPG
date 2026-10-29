class AddInitialExtraEquipmentToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :initial_extra_equipment_keys, :jsonb, default: [], null: false
  end
end
