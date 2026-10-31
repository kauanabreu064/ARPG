class ManageCharacterInventory
  class Error < StandardError; end

  def self.call(sheet:, actor:, action:, attributes:)
    sheet.with_lock do
      campaign = sheet.campaign_membership.campaign
      viewer = campaign.campaign_memberships.find_by(user: actor)
      unless viewer && (viewer.master? || viewer.id == sheet.campaign_membership_id) && sheet.creation_completed? && campaign.reload.in_progress?
        raise Error, "O inventário só pode ser alterado pelo dono da ficha ou mestre durante a campanha."
      end
      values = attributes.to_h.stringify_keys
      raise Error, "O inventário mudou. Confira os dados e tente novamente." unless values["revision"] == sheet.inventory_revision

      before = CharacterSheetSnapshot.capture(sheet)
      items = sheet.current_inventory
      case action
      when "add"
        item = InventoryCatalog.entries(campaign: campaign)[values["catalog_key"]]
        raise Error, "Escolha um item do catálogo." unless item
        quantity = integer(values["quantity"])
        origin = item["proposal_id"] ? "Personalizado — proposta ##{item.fetch('proposal_id')}" : "Adicionado durante a campanha"
        items << InventoryCatalog.build(id: SecureRandom.uuid, name: item.fetch("name"), origin: origin, item: item, quantity: quantity)
      when "update", "remove", "choose_weapon", "consume"
        item = items.find { |entry| entry["id"] == values["item_id"] }
        raise ActiveRecord::RecordNotFound unless item
        if action == "remove"
          items.delete(item)
        elsif action == "consume"
          amount = integer(values["quantity"])
          raise Error, "Informe uma quantidade entre 1 e #{item['quantity']}." unless amount && amount.positive? && amount <= item["quantity"]
          item["quantity"] -= amount
          items.delete(item) if item["quantity"].zero?
        elsif action == "choose_weapon"
          key = values["weapon_key"]
          unless item["weapon_choice"] && InventoryCatalog::MELEE_KEYS.include?(key)
            raise Error, "Escolha uma das armas brancas disponíveis."
          end
          item["name"] = CommonEquipment::CATALOG.fetch(key).fetch("name")
          item["scarcity"] = CommonEquipment::CATALOG.fetch(key).fetch("scarcity")
          item["weapon_choice"] = false
        else
          item["quantity"] = integer(values["quantity"])
          item["quality"] = integer(values["quality"])
          item["notes"] = values.fetch("notes", "")
        end
      else
        raise Error, "Operação desconhecida."
      end
      return if items == before.fetch("presentation").fetch("inventory")

      sheet.inventory_items = items
      sheet.save!
      after = CharacterSheetSnapshot.capture(sheet)
      sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, event_type: "inventory_update",
        before_snapshot: before, field_changes: { "inventory_items" => [ before.fetch("presentation").fetch("inventory"), after.fetch("presentation").fetch("inventory") ] },
        resource_changes: {})
    end
  end

  def self.integer(value)
    value.to_s.match?(/\A\d+\z/) ? value.to_i : nil
  end
end
