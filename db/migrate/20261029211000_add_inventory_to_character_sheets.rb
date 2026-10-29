class AddInventoryToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :inventory_items, :jsonb
  end
end
