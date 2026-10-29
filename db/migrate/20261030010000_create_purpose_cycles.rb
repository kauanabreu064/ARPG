class CreatePurposeCycles < ActiveRecord::Migration[8.1]
  def change
    create_table :purpose_cycles do |t|
      t.references :campaign, null: false, foreign_key: true
      t.references :started_by, null: false, foreign_key: { to_table: :users }
      t.integer :number, null: false
      t.integer :status, null: false, default: 0
      t.string :request_token, null: false
      t.timestamps
    end
    add_index :purpose_cycles, [ :campaign_id, :number ], unique: true
    add_index :purpose_cycles, [ :campaign_id, :request_token ], unique: true
    add_index :purpose_cycles, :campaign_id, unique: true, where: "status IN (0, 1)", name: "one_open_purpose_cycle"
    create_table :purpose_cycle_participants do |t|
      t.references :purpose_cycle, null: false, foreign_key: true
      t.references :campaign_membership, null: false, foreign_key: true
      t.integer :role, null: false
      t.text :description, null: false, default: ""
      t.datetime :submitted_at
      t.references :selected_participant, foreign_key: { to_table: :purpose_cycle_participants }
      t.references :replacement_participant, foreign_key: { to_table: :purpose_cycle_participants }
      t.datetime :confirmed_at
      t.datetime :fulfilled_at
      t.references :fulfilled_by, foreign_key: { to_table: :users }
      t.references :renewed_in_cycle, foreign_key: { to_table: :purpose_cycles }
      t.timestamps
    end
    add_index :purpose_cycle_participants, [ :purpose_cycle_id, :campaign_membership_id ], unique: true, name: "one_participant_per_purpose_cycle"
    add_column :collective_purpose_proposals, :fulfilled_at, :datetime
    add_reference :collective_purpose_proposals, :fulfilled_by, foreign_key: { to_table: :users }
    add_reference :collective_purpose_proposals, :renewed_in_cycle, foreign_key: { to_table: :purpose_cycles }
    create_table :purpose_activity_entries do |t|
      t.references :campaign, null: false, foreign_key: true
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.string :actor_name, null: false
      t.string :event_label, null: false
      t.jsonb :details, null: false, default: {}
      t.timestamps
    end
  end
end
