class CollectivePurposeProposal < ApplicationRecord
  belongs_to :campaign_membership

  validates :description, presence: true
end
