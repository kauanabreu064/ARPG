class CollectivePurposeSelection < ApplicationRecord
  belongs_to :campaign_membership
  belongs_to :collective_purpose_proposal

  validates :campaign_membership_id, uniqueness: true
  validate :eligible_choice
  validate :confirmed_choice_is_locked, on: :update

  private

  def eligible_choice
    return unless campaign_membership && collective_purpose_proposal

    campaign = campaign_membership.campaign
    unless campaign_membership.player? && campaign_membership.character_sheet&.creation_completed? &&
        campaign.character_creation? && campaign.collective_proposals_ready?
      errors.add(:base, "A etapa de adesão ainda não está disponível.")
    end
    author = collective_purpose_proposal.campaign_membership
    if author.id == campaign_membership_id || author.campaign_id != campaign.id
      errors.add(:collective_purpose_proposal, "deve ser de outro participante desta campanha.")
    end
  end

  def confirmed_choice_is_locked
    if confirmed_at_in_database.present? && has_changes_to_save?
      errors.add(:base, "A adesão já foi confirmada.")
    end
  end
end
