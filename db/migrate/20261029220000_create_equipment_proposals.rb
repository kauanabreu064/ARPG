class CreateEquipmentProposals < ActiveRecord::Migration[8.1]
  def change
    create_table :equipment_proposals do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.references :revision_of, foreign_key: { to_table: :equipment_proposals }
      t.string :request_token, null: false, limit: 36
      t.string :name, null: false, limit: 200
      t.integer :kind, null: false
      t.text :description, null: false
      t.text :effects, null: false, default: ""
      t.integer :scarcity, null: false
      t.integer :quality, null: false, default: 3
      t.integer :status, null: false, default: 0
      t.text :review_comment, null: false, default: ""
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :equipment_proposals, [ :character_sheet_id, :request_token ], unique: true
    add_index :equipment_proposals, :status
  end
end
