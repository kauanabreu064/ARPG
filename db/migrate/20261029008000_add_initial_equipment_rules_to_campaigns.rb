class AddInitialEquipmentRulesToCampaigns < ActiveRecord::Migration[8.1]
  def change
    add_column :campaigns, :initial_equipment_extras_allowed, :boolean, default: false, null: false
    add_column :campaigns, :initial_equipment_scarcity_limit, :integer
  end
end
