class AddAdvancedStageApprovalToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :advanced_stage_approved, :boolean, default: false, null: false
    add_column :character_sheets, :advanced_stage_applied, :boolean, default: false, null: false
  end
end
