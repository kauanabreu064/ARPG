class Campaign < ApplicationRecord
    has_many :campaign_memberships, dependent: :destroy
    has_many :users, through: :campaign_memberships
    has_many :character_sheets, through: :campaign_memberships
    has_many :campaign_invitations, dependent: :destroy

    enum :status, {
      character_creation: 0,
      in_progress: 1,
      finished: 2
    }

    validates :name, presence: true
end
