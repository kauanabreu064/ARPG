class CreateAssimilationEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :mutation_bonuses, :jsonb, null: false, default: {}
    add_column :character_sheets, :assimilation_pressure, :integer, null: false, default: 0
    add_column :character_sheets, :initial_assimilation_level, :integer
    add_column :shop_purchases, :campaign_step, :integer
    create_table :assimilation_events do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :started_by, null: false, foreign_key: { to_table: :users }
      t.string :request_token, null: false
      t.integer :kind, null: false
      t.integer :status, null: false, default: 0
      t.integer :level, null: false
      t.jsonb :before_levels, null: false
      t.jsonb :after_levels, null: false
      t.jsonb :symbols, null: false, default: {}
      t.jsonb :cards, null: false, default: {}
      t.jsonb :spent, null: false, default: { A: 0, B: 0, C: 0 }
      t.jsonb :allowed_singular_cards, null: false, default: []
      t.boolean :clarity_of_purpose, null: false, default: false
      t.timestamps
    end
    add_index :assimilation_events, [ :character_sheet_id, :request_token ], unique: true
    add_index :assimilation_events, :character_sheet_id, unique: true, where: "kind = 0 AND status NOT IN (4, 5)", name: "one_initial_assimilation_per_sheet"
    create_table :acquired_mutations do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :assimilation_event, null: false, foreign_key: true
      t.string :request_token, null: false
      t.string :mutation_key, null: false
      t.string :name, null: false
      t.string :card_name, null: false
      t.text :description, null: false
      t.jsonb :cost, null: false
      t.jsonb :bonuses, null: false, default: {}
      t.integer :status, null: false, default: 0
      t.timestamps
    end
    add_index :acquired_mutations, [ :character_sheet_id, :request_token ], unique: true
    add_index :acquired_mutations, [ :character_sheet_id, :mutation_key ], unique: true, where: "status = 0", name: "one_active_mutation_per_sheet"
  end
end
