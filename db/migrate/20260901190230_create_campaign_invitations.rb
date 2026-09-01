class CreateCampaignInvitations < ActiveRecord::Migration[8.1]
  def change
    create_table :campaign_invitations do |t|
      t.references :campaign, null: false, foreign_key: true
      t.datetime :used_at

      t.timestamps
    end
  end
end
