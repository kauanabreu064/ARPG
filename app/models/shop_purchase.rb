class ShopPurchase < ApplicationRecord
  belongs_to :character_sheet
  belongs_to :characteristic_request, class_name: "ShopCharacteristicRequest", optional: true
  enum :status, { active: 0, refunded: 1, reverted: 2 }

  validates :kind, inclusion: { in: %w[aptitude characteristic] }
  validates :cost, numericality: { only_integer: true, greater_than: 0 }
  validates :item_key, :item_name, presence: true
  validates :request_token, format: { with: /\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/i }
end
