class CollectivePurposeSelection < ApplicationRecord
  belongs_to :campaign_membership
  belongs_to :collective_purpose_proposal
  belongs_to :replacement_proposal, class_name: "CollectivePurposeProposal", optional: true

  validates :campaign_membership_id, uniqueness: true
  validate :replacement_is_eligible
  validate :eligible_choice
  validate :confirmed_choice_is_locked, on: :update

  def can_replace_own_purpose?
    confirmed_at.present? && replacement_proposal_id_in_database.nil? &&
      campaign_membership.campaign.character_creation? &&
      campaign_membership.campaign.all_players_ready? &&
      !campaign_membership.collective_purpose_proposals.first&.active?
  end

  def replace_own_purpose(proposal_id)
    campaign_membership.campaign.with_lock do
      reload
      if proposal_id.blank?
        errors.add(:base, "Escolha uma proposta para substituir seu propósito inerte.")
        next false
      end
      update(replacement_proposal_id: proposal_id)
    end
  end

  def current_purposes
    [ replacement_proposal || campaign_membership.collective_purpose_proposals.first,
      collective_purpose_proposal ].compact
  end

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

  def replacement_is_eligible
    return unless will_save_change_to_replacement_proposal_id?

    unless can_replace_own_purpose?
      errors.add(:base, "A substituição só é permitida para seu propósito inerte após todas as adesões.")
    end
    proposal = replacement_proposal
    unless proposal && campaign_membership && proposal.campaign_membership.campaign_id == campaign_membership.campaign_id &&
        proposal.campaign_membership_id != campaign_membership_id && proposal.id != collective_purpose_proposal_id
      errors.add(:replacement_proposal, "deve ser outra proposta desta campanha, diferente da adesão já confirmada.")
    end
  end

  def confirmed_choice_is_locked
    if confirmed_at_in_database.present? &&
        (changes_to_save.keys - %w[replacement_proposal_id updated_at]).any?
      errors.add(:base, "A adesão já foi confirmada.")
    end
  end
end
