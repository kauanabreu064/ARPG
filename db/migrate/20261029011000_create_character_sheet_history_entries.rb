class CreateCharacterSheetHistoryEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :character_sheet_history_entries do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.jsonb :before_snapshot, null: false
      t.jsonb :resource_changes, null: false
      t.timestamps
    end
  end
end
