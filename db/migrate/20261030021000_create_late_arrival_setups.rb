class CreateLateArrivalSetups < ActiveRecord::Migration[8.1]
  def change
    create_table :late_arrival_setups do |t|
      t.references :campaign_membership, null: false, foreign_key: true, index: { unique: true }
      t.integer :additional_xp, null: false, default: 0
      t.jsonb :items, null: false, default: []
      t.references :updated_by, null: false, foreign_key: { to_table: :users }
      t.references :confirmed_by, foreign_key: { to_table: :users }
      t.datetime :confirmed_at
      t.timestamps
    end
    add_column :character_sheets, :late_arrival_bonus_applied, :boolean, null: false, default: false
  end
end
