class CreateCharacterSheetRestorationRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :character_sheet_restoration_requests do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :history_entry, null: false, foreign_key: { to_table: :character_sheet_history_entries }
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.integer :status, null: false, default: 0
      t.jsonb :requested_snapshot, null: false
      t.jsonb :reviewed_snapshot
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :character_sheet_restoration_requests, [ :character_sheet_id, :history_entry_id, :requested_by_id ],
      unique: true, where: "status = 0", name: "unique_pending_sheet_restore_request"
    add_column :character_sheet_history_entries, :event_type, :string, default: "resource_update", null: false
    add_column :character_sheet_history_entries, :actor_name, :string
    add_column :character_sheet_history_entries, :field_changes, :jsonb, default: {}, null: false
    add_reference :character_sheet_history_entries, :restoration_request,
      foreign_key: { to_table: :character_sheet_restoration_requests }, index: { unique: true }
  end
end
