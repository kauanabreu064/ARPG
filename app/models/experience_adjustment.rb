class ExperienceAdjustment < ApplicationRecord
  belongs_to :campaign
  belongs_to :actor, class_name: "User"
  has_many :history_entries, class_name: "CharacterSheetHistoryEntry"

  validates :direction, inclusion: { in: %w[grant withdraw] }
  validates :amount, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 2_147_483_647 }
  validates :request_token, format: { with: /\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/i }
  validates :target_membership_ids, presence: true

  def signed_amount
    direction == "withdraw" ? -amount : amount
  end
end
