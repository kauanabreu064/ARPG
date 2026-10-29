class CreateExperienceShop < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :campaign_aptitude_upgrades, :jsonb, default: {}, null: false
    add_column :character_sheets, :campaign_characteristic_keys, :jsonb, default: [], null: false
    create_table :shop_characteristic_requests do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.string :item_key, null: false
      t.string :sense
      t.integer :status, default: 0, null: false
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :shop_characteristic_requests, [ :character_sheet_id, :item_key ], unique: true,
      where: "status IN (0, 1)", name: "one_open_shop_characteristic_request"
    create_table :shop_purchases do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.references :characteristic_request, foreign_key: { to_table: :shop_characteristic_requests }, index: { unique: true }
      t.string :kind, null: false
      t.string :item_key, null: false
      t.string :item_name, null: false
      t.integer :cost, null: false
      t.integer :from_level
      t.integer :to_level
      t.string :sense
      t.string :request_token, null: false
      t.integer :status, default: 0, null: false
      t.datetime :refunded_at
      t.timestamps
    end
    add_index :shop_purchases, [ :character_sheet_id, :request_token ], unique: true
    add_reference :character_sheet_history_entries, :shop_purchase, foreign_key: true
  end
end
