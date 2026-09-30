class CampaignMembership < ApplicationRecord
  has_one :character_sheet

  has_many :collective_purpose_proposals,
           dependent: :destroy

  belongs_to :user
  belongs_to :campaign

  enum :role, {
    master: 0,
    player: 1
  }

  validates :user_id, uniqueness: { scope: :campaign_id }
end
