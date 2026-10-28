class CreateCollectivePurposeSelections < ActiveRecord::Migration[8.1]
  def change
    create_table :collective_purpose_selections do |t|
      t.references :campaign_membership, null: false, foreign_key: true, index: { unique: true }
      t.references :collective_purpose_proposal, null: false, foreign_key: true
      t.datetime :confirmed_at
      t.timestamps
    end
  end
end
