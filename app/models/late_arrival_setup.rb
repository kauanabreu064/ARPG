class LateArrivalSetup < ApplicationRecord
  belongs_to :campaign_membership
  belongs_to :updated_by, class_name: "User"
  belongs_to :confirmed_by, class_name: "User", optional: true
  validates :additional_xp, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2_147_483_640 }
  validate do
    valid = items.is_a?(Array) && items.size <= 100 && items.all? do |item|
      item.is_a?(Hash) && item["id"].is_a?(String) && item["name"].is_a?(String) && item["name"].present? && item["name"].size <= 200 &&
        item["quantity"].is_a?(Integer) && item["quantity"].between?(1, 1_000_000) && InventoryCatalog::QUALITY.key?(item["quality"]) &&
        (item["scarcity"].nil? || (item["scarcity"].is_a?(Integer) && item["scarcity"].between?(0, 6))) &&
        item["notes"].is_a?(String) && item["notes"].size <= 2000 &&
        item["description"].is_a?(String) && item["description"].size <= 4000 && item["effects"].is_a?(String) && item["effects"].size <= 4000
    end
    errors.add(:items, "contém equipamento, quantidade ou Qualidade inválidos.") unless valid
  end

  def confirmed?
    confirmed_at.present? && confirmed_by_id.present?
  end

  def revision
    Digest::SHA256.hexdigest(JSON.generate(CharacterSheetSnapshot.canonical(attributes.except("id", "created_at", "updated_at"))))
  end
end
