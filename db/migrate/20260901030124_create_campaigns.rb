class CreateCampaigns < ActiveRecord::Migration[8.1]
  def change
    create_table :campaigns do |t|
      t.string :name, null: false
      t.integer :status, default: 0, null: false

      t.timestamps
    end
  end
end
