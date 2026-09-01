class RemoveUserFromCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    remove_reference :character_sheets, :user, foreign_key: true

    change_column_null :character_sheets,
                       :campaign_membership_id,
                       false
  end
end
