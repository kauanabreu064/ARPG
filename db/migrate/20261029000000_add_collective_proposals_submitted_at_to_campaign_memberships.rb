class AddCollectiveProposalsSubmittedAtToCampaignMemberships < ActiveRecord::Migration[8.1]
  def change
    add_column :campaign_memberships, :collective_proposals_submitted_at, :datetime
  end
end
