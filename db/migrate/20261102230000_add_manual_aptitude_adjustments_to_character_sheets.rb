class AddManualAptitudeAdjustmentsToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :manual_aptitude_adjustments, :jsonb, default: {}, null: false
  end
end
