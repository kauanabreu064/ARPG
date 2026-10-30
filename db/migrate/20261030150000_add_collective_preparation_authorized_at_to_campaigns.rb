class AddCollectivePreparationAuthorizedAtToCampaigns < ActiveRecord::Migration[8.1]
  def change
    add_column :campaigns, :collective_preparation_authorized_at, :datetime
  end
end
