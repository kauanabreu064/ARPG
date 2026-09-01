class AddCoreFieldsToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    # Dados básicos
    add_column :character_sheets, :age, :integer
    add_column :character_sheets, :generation, :integer
    # Origens
    add_column :character_sheets, :significant_event, :text
    add_column :character_sheets, :occupation, :text
    # Instintos
    add_column :character_sheets, :influence, :integer, default: 1, null: false
    add_column :character_sheets, :perception, :integer, default: 1, null: false
    add_column :character_sheets, :potency, :integer, default: 1, null: false
    add_column :character_sheets, :reaction, :integer, default: 1, null: false
    add_column :character_sheets, :resolution, :integer, default: 1, null: false
    add_column :character_sheets, :sagacity, :integer, default: 1, null: false
    # Conhecimentos
    add_column :character_sheets, :biology, :integer, default: 0, null: false
    add_column :character_sheets, :erudition, :integer, default: 0, null: false
    add_column :character_sheets, :engineering, :integer, default: 0, null: false
    add_column :character_sheets, :geography, :integer, default: 0, null: false
    add_column :character_sheets, :medicine, :integer, default: 0, null: false
    add_column :character_sheets, :security, :integer, default: 0, null: false
    # Praticas
    add_column :character_sheets, :weapons, :integer, default: 0, null: false
    add_column :character_sheets, :athletics, :integer, default: 0, null: false
    add_column :character_sheets, :expression, :integer, default: 0, null: false
    add_column :character_sheets, :stealth, :integer, default: 0, null: false
    add_column :character_sheets, :manufacturing, :integer, default: 0, null: false
    add_column :character_sheets, :survival, :integer, default: 0, null: false
    # Cabo de Guerra
    add_column :character_sheets, :determination_level, :integer, default: 9, null: false
    add_column :character_sheets, :determination_points, :integer
    add_column :character_sheets, :assimilation_level, :integer, default: 1, null: false
    add_column :character_sheets, :assimilation_points, :integer
    # Saúde
    add_column :character_sheets, :health_points, :integer
    # Experiência
    add_column :character_sheets, :experience_points, :integer, default: 7, null: false
    # conclusao da ficha
    add_column :character_sheets, :creation_completed, :boolean, default: false, null: false
  end
end
