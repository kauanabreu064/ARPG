class ReplaceTemporaryHealthWithCharacteristics < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :character_sheets, "temporary_health_points >= 0", name: "character_sheets_temporary_health_nonnegative"
    remove_column :character_sheets, :temporary_health_points, :integer, default: 0, null: false
    add_column :character_sheets, :characteristic_keys, :jsonb, default: [], null: false
    add_column :character_sheets, :keen_sense, :string
  end
end
