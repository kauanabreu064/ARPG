module CharacterInventory
  extend ActiveSupport::Concern

  included do
    validate :validate_inventory_items
  end

  def current_inventory
    inventory_items.nil? ? InventoryCatalog.initial_items(self) : InventoryCatalog.stack_package_ammunition(inventory_items.deep_dup)
  end

  def inventory_revision
    Digest::SHA256.hexdigest(JSON.generate(CharacterSheetSnapshot.canonical(current_inventory)))
  end

  private

  def validate_inventory_items
    return if inventory_items.nil?

    valid = inventory_items.is_a?(Array) && inventory_items.size <= 500 && inventory_items.all? do |item|
      item.is_a?(Hash) && item["id"].is_a?(String) && item["id"].present? &&
        item["name"].is_a?(String) && item["name"].present? && item["name"].size <= 200 &&
        item["quantity"].is_a?(Integer) && item["quantity"].between?(1, 1_000_000) &&
        InventoryCatalog::QUALITY.key?(item["quality"]) && item["notes"].is_a?(String) && item["notes"].size <= 2000
    end
    valid &&= inventory_items.map { |item| item["id"] }.uniq.size == inventory_items.size
    errors.add(:inventory_items, "contém itens inválidos (quantidade, Qualidade ou anotações).") unless valid
  end
end
