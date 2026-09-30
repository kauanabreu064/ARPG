class CreateCollectivePurposeProposals < ActiveRecord::Migration[8.1]
  def change
    create_table :collective_purpose_proposals do |t|
      t.references :campaign_membership,
                   null: false,
                   foreign_key: true

      t.text :description, null: false

      t.timestamps
    end
  end
end
