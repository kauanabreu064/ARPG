class AddSyncVersionToCampaigns < ActiveRecord::Migration[8.1]
  def change
    add_column :campaigns, :sync_version, :bigint, null: false, default: 0
  end
end
