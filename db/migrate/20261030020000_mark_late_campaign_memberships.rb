class MarkLateCampaignMemberships < ActiveRecord::Migration[8.1]
  def change
    add_column :campaign_memberships, :joined_after_start, :boolean, null: false, default: false
  end
end
