class CampaignMembership < ApplicationRecord
  has_one :collective_purpose_selection, dependent: :destroy
  has_one :late_arrival_setup, dependent: :destroy
  has_one :character_sheet

  has_many :collective_purpose_proposals,
           dependent: :destroy

  accepts_nested_attributes_for :collective_purpose_proposals, reject_if: :all_blank, allow_destroy: true
  validate :collective_proposal_limit
  validate :submitted_collective_proposal_count

  def current_collective_purposes
    selection = CollectivePurposeSelection.find_by(campaign_membership_id: id)
    original = selection&.confirmed_at.present? ? selection.current_purposes : []
    recurring = PurposeCycleParticipant.where(campaign_membership: self).where.not(confirmed_at: nil).includes(:selected_participant, :replacement_participant).order(:id).flat_map(&:current_purposes)
    (original + recurring).reject(&:fulfilled?).uniq(&:reference)
  end

  def collective_purposes_available?
    campaign.character_creation? && campaign.collective_preparation_authorized_at.present? && campaign.individual_sheets_ready? && (master? || character_sheet&.creation_completed?)
  end

  def can_edit_collective_purposes?
    collective_purposes_available? && collective_proposals_submitted_at.nil?
  end

  def save_collective_draft(attributes, submit: false)
    with_lock do
      unless can_edit_collective_purposes?
        errors.add(:base, "A proposta não pode mais ser editada.")
        next false
      end

      assign_attributes(attributes)
      self.collective_proposals_submitted_at = Time.current if submit
      save
    end
  end

  def save_collective_selection(proposal_id, confirm: false)
    with_lock do
      selection = collective_purpose_selection || build_collective_purpose_selection
      selection.collective_purpose_proposal_id = proposal_id
      selection.confirmed_at = Time.current if confirm
      selection.save
    end
  end

  belongs_to :user
  belongs_to :campaign

  enum :role, {
    master: 0,
    player: 1
  }

  validates :user_id, uniqueness: { scope: :campaign_id }
  private

  def collective_proposal_limit
    if active_collective_proposals.size > 1
      errors.add(:base, "Você pode propor apenas 1 propósito coletivo.")
    end
  end
  def active_collective_proposals
    collective_purpose_proposals.reject(&:marked_for_destruction?)
  end

  def submitted_collective_proposal_count
    if collective_proposals_submitted_at.present? && active_collective_proposals.size != 1
      errors.add(:base, "Preencha uma proposta antes de confirmar o envio.")
    end
  end
end
