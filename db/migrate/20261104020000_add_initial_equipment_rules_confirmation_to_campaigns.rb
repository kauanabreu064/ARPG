class AddInitialEquipmentRulesConfirmationToCampaigns < ActiveRecord::Migration[8.1]
  def up
    add_column :campaigns, :initial_equipment_rules_confirmed_at, :datetime
    # Existing campaigns already passed the invitation stage. Preserve their flow.
    execute "UPDATE campaigns SET initial_equipment_rules_confirmed_at = created_at"
  end

  def down
    remove_column :campaigns, :initial_equipment_rules_confirmed_at
  end
end
