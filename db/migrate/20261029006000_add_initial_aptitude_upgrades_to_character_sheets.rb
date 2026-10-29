class AddInitialAptitudeUpgradesToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :initial_aptitude_upgrades, :jsonb, default: {}, null: false
  end
end
