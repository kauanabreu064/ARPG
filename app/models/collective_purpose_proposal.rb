class CollectivePurposeProposal < ApplicationRecord
  belongs_to :fulfilled_by, class_name: "User", optional: true
  belongs_to :renewed_in_cycle, class_name: "PurposeCycle", optional: true
  belongs_to :campaign_membership

  has_many :collective_purpose_selections, dependent: :destroy

  def reference
    "legacy:#{id}"
  end

  def fulfilled?
    fulfilled_at.present?
  end

  def active?
    return false if fulfilled?

    supporters = CollectivePurposeSelection.where.not(confirmed_at: nil)
      .where("collective_purpose_proposal_id = :id OR replacement_proposal_id = :id", id: id)
      .joins(:campaign_membership).where(campaign_memberships: { role: :player })
      .distinct.count(:campaign_membership_id)
    author_kept_purpose = !CollectivePurposeSelection.where(campaign_membership_id: campaign_membership_id)
      .where.not(replacement_proposal_id: nil).exists?
    supporters += 1 if campaign_membership.player? && author_kept_purpose
    supporters >= 2
  end

  validates :description, presence: true
end
