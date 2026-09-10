class CreatePersonalPurposes < ActiveRecord::Migration[8.1]
  def change
    create_table :personal_purposes do |t|
      t.references :character_sheet, null: false, foreign_key: true
      t.text :description

      t.timestamps
    end
  end
end
