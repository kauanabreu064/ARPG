class AddInitialArtifactToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_column :character_sheets, :initial_artifact_key, :string
  end
end
