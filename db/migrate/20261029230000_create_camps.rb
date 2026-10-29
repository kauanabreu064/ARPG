class CreateCamps < ActiveRecord::Migration[8.1]
  def change
    create_table :camps do |t|
      t.references :campaign, null: false, foreign_key: true, index: { unique: true }
      t.string :name, null: false, default: "Acampamento"
      t.string :location
      t.integer :population
      t.integer :population_capacity
      t.integer :reserves_capacity
      t.integer :mobility
      t.integer :defense
      t.integer :morale
      t.integer :belligerence
      t.jsonb :resources, null: false, default: {}
      t.text :notes, null: false, default: ""
      t.timestamps
    end
    create_table :camp_npcs do |t|
      t.references :camp, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :health_current
      t.integer :health_maximum
      t.text :satisfaction, null: false, default: ""
      t.text :notes, null: false, default: ""
      t.timestamps
    end
    create_table :camp_npc_requests do |t|
      t.references :camp_npc, null: false, foreign_key: true
      t.text :description, null: false
      t.integer :status, null: false, default: 0
      t.timestamps
    end
    create_table :camp_history_entries do |t|
      t.references :camp, null: false, foreign_key: true
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.string :actor_name, null: false
      t.string :event_label, null: false
      t.jsonb :before_state, null: false
      t.jsonb :after_state, null: false
      t.timestamps
    end
  end
end
