class AddCreationTokensToCampaignsAndInvitations < ActiveRecord::Migration[8.1]
  def change
    add_column :campaigns, :creation_token, :string
    add_index :campaigns, :creation_token, unique: true
    add_column :campaign_invitations, :creation_token, :string
    add_index :campaign_invitations, [ :campaign_id, :creation_token ], unique: true
  end
end
