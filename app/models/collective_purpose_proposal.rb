class CollectivePurposeProposal < ApplicationRecord
  belongs_to :campaign_membership

  has_many :collective_purpose_selections, dependent: :destroy

  def active?
    supporters = collective_purpose_selections.where.not(confirmed_at: nil)
      .joins(:campaign_membership).where(campaign_memberships: { role: :player }).count
    supporters += 1 if campaign_membership.player?
    supporters >= 2
  end

  validates :description, presence: true
end
