class AddTemporaryHealthPointsToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :temporary_health_points, :integer, default: 0, null: false
    add_check_constraint :character_sheets, "temporary_health_points >= 0",
      name: "character_sheets_temporary_health_nonnegative"
  end
end
