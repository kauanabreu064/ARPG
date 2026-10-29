class CreateExperienceAdjustments < ActiveRecord::Migration[8.1]
  def change
    create_table :experience_adjustments do |t|
      t.references :campaign, null: false, foreign_key: true
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.string :direction, null: false
      t.integer :amount, null: false
      t.string :request_token, null: false
      t.jsonb :target_membership_ids, null: false
      t.timestamps
    end
    add_index :experience_adjustments, [ :campaign_id, :request_token ], unique: true
    add_reference :character_sheet_history_entries, :experience_adjustment, foreign_key: true
  end
end
