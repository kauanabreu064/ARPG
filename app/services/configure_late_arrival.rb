class ConfigureLateArrival
  class Error < StandardError; end

  def self.call(member:, actor:, operation:, revision:, attributes:)
    member.with_lock do
      campaign = member.campaign.reload
      raise ActiveRecord::RecordNotFound unless campaign.campaign_memberships.find_by(user: actor)&.master?
      raise Error, "A configuração só está disponível para jogador tardio em campanha em andamento." unless member.player? && member.joined_after_start? && campaign.in_progress?
      raise Error, "A ficha já foi concluída; use os ajustes de XP e inventário da campanha." if member.character_sheet&.creation_completed?
      setup = member.late_arrival_setup || member.build_late_arrival_setup(updated_by: actor)
      raise Error, "A configuração mudou. Confira os valores atualizados." unless setup.revision == revision
      values = attributes.to_h.stringify_keys
      case operation
      when "xp"
        setup.additional_xp = values["additional_xp"]
      when "add_catalog", "add_custom"
        if operation == "add_custom" && values["scarcity"].present? && integer(values["scarcity"]).nil?
          raise Error, "Escassez inválida."
        end
        item = operation == "add_catalog" ? InventoryCatalog.entries(campaign: campaign)[values["catalog_key"]]&.deep_dup : {
          "name" => values["name"].to_s.strip, "description" => values.fetch("description", "").to_s,
          "effects" => values.fetch("effects", "").to_s, "scarcity" => values["scarcity"].present? ? integer(values["scarcity"]) : nil
        }
        raise Error, "Escolha um equipamento disponível nesta campanha." unless item
        item["quality"] = integer(values["quality"])
        entry = InventoryCatalog.build(id: "late:#{SecureRandom.uuid}", name: item.fetch("name"), origin: "Adicional de entrada definido pelo mestre", item: item, quantity: integer(values["quantity"]))
        entry["notes"] = values.fetch("notes", "").to_s
        setup.items = setup.items + [ entry ]
      when "remove"
        raise ActiveRecord::RecordNotFound unless setup.items.any? { |item| item.fetch("id") == values["item_id"] }
        setup.items = setup.items.reject { |item| item.fetch("id") == values["item_id"] }
      when "confirm"
        return setup if setup.confirmed?
        setup.confirmed_by = actor
        setup.confirmed_at = Time.current
      else
        raise Error, "Operação inválida."
      end
      if operation != "confirm" && setup.changed?
        setup.confirmed_at = nil
        setup.confirmed_by = nil
      end
      setup.updated_by = actor
      setup.save!
      setup
    end
  end

  def self.integer(value)
    value.to_s.match?(/\A\d+\z/) ? value.to_i : nil
  end
end
