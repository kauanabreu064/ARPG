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

    def all_players_ready?
      players = campaign_memberships.select do |membership|
        membership.player?
      end

      players.any? && players.all? do |membership|
        membership.character_sheet.present? &&
          membership.character_sheet.creation_completed?
      end
    end

    validates :name, presence: true
end
