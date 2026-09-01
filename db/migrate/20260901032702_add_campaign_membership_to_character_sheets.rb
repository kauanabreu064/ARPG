class AddCampaignMembershipToCharacterSheets < ActiveRecord::Migration[8.1]
  def change
    add_reference :character_sheets,
                  :campaign_membership,
                  null: true,
                  foreign_key: true,
                  index: { unique: true }
  end
end
