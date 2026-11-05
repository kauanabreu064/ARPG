class Campaign < ApplicationRecord
    has_many :purpose_cycles, dependent: :destroy
    has_many :purpose_activity_entries, dependent: :destroy
    has_one :camp, dependent: :destroy
    has_many :campaign_memberships, dependent: :destroy
    has_many :users, through: :campaign_memberships
    has_many :character_sheets, through: :campaign_memberships
    has_many :equipment_proposals, through: :character_sheets
    has_many :campaign_invitations, dependent: :destroy

    enum :status, {
      character_creation: 0,
      in_progress: 1,
      finished: 2
    }

    def individual_sheets_ready?
      players = campaign_memberships.where(role: :player, joined_after_start: false).includes(:character_sheet).to_a
      players.any? && players.all? { |player| player.character_sheet&.creation_completed? }
    end

    def all_players_ready?
      players = campaign_memberships.where(joined_after_start: false).select do |membership|
        membership.player?
      end

      collective_proposals_ready? && players.any? && players.all? do |membership|
        membership.character_sheet.present? &&
          membership.character_sheet.creation_completed? &&
          membership.collective_purpose_selection&.confirmed_at.present?
      end
    end

    def collective_proposals_ready?
      members = campaign_memberships.where(joined_after_start: false).to_a
      members.any?(&:player?) && members.any?(&:master?) && members.all? do |member|
        member.collective_proposals_submitted_at.present? && member.collective_purpose_proposals.size == 1
      end
    end

    def current_purpose_records
      legacy = CollectivePurposeProposal.joins(:campaign_membership)
        .where(campaign_memberships: { campaign_id: id }).where.not(campaign_memberships: { collective_proposals_submitted_at: nil }).order(:id).to_a
      legacy = [] if character_creation? && !collective_proposals_ready?
      recurring = PurposeCycleParticipant.joins(:purpose_cycle).where(purpose_cycles: { campaign_id: id }).where.not(submitted_at: nil).order(:id).select do |proposal|
        proposal.purpose_cycle.participants.player.where.not(confirmed_at: nil).exists?
      end
      legacy + recurring
    end

    validates :initial_equipment_extras_allowed, inclusion: { in: [ true, false ] }
    validates :initial_equipment_scarcity_limit,
      numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 6 }, allow_nil: true
    validates :initial_equipment_scarcity_limit, presence: true, if: :initial_equipment_extras_allowed?
    validates :creation_token, format: { with: /\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/i }, allow_nil: true
    validates :name, presence: true

    def initial_equipment_rules_configured?
      initial_equipment_rules_confirmed_at.present?
    end
end
