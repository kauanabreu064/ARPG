class InventoryCatalog
  QUALITY = { 0 => "Quebrado", 1 => "Defeituoso", 2 => "Comprometido", 3 => "Padrão",
    4 => "Reforçado", 5 => "Superior", 6 => "Obra-Prima" }.freeze
  MELEE_KEYS = %w[faca lanca facao machado espada canivete].freeze

  def self.entries(campaign: nil)
    common = CommonEquipment::CATALOG.to_h { |key, item| [ "common:#{key}", item ] }
    artifacts = InitialArtifact::CATALOG.to_h { |key, item| [ "artifact:#{key}", item ] }
    custom = campaign ? campaign.equipment_proposals.approved.to_h { |proposal| [ "custom:#{proposal.id}", proposal.catalog_entry ] } : {}
    common.merge(artifacts).merge(custom)
  end

  def self.search(query: nil, kind: nil, campaign: nil)
    text = ActiveSupport::Inflector.transliterate(query.to_s).downcase.strip
    entries(campaign: campaign).select do |key, item|
      item_kind = item["kind"] || (key.start_with?("artifact:") ? "artifact" : "common")
      matches_kind = !%w[common artifact].include?(kind) || item_kind == kind
      matches_kind && ActiveSupport::Inflector.transliterate(item.fetch("name")).downcase.include?(text)
    end
  end

  def self.initial_items(sheet)
    items = []
    package = sheet.equipment_package
    Array(package&.fetch("items")).each_with_index do |name, index|
      names = case name
      when "Duas armas brancas (por exemplo, lança e machado)" then [ "Arma branca a escolher", "Arma branca a escolher" ]
      when "Três livros" then Array.new(3, "Livro")
      when "Aljava com 10 flechas" then [ "Aljava", *Array.new(10, "Flecha") ]
      else [ name ]
      end
      names.each_with_index do |label, part|
        items << build(id: "package:#{index}:#{part}", name: label, origin: "Pacote #{package.fetch('name')}",
          weapon_choice: label == "Arma branca a escolher")
      end
    end
    Array(sheet.initial_extra_equipment_keys).each_with_index do |key, index|
      item = CommonEquipment::CATALOG.fetch(key)
      items << build(id: "extra:#{index}", name: item.fetch("name"), origin: "Equipamento inicial extra", item: item)
    end
    if (item = sheet.initial_artifact)
      items << build(id: "initial-artifact", name: item.fetch("name"), origin: "Artefato inicial", item: item)
    end
    stack_package_ammunition(items)
  end

  # Preserve separately edited arrows and weapons that still require a choice.
  # Keep the first ID so existing inventory links remain usable.
  def self.stack_package_ammunition(items)
    stacks = {}
    items.each_with_object([]) do |item, result|
      unless item["name"] == "Flecha" && item["id"].start_with?("package:") && item["quantity"].is_a?(Integer)
        result << item
        next
      end
      signature = item.except("id", "quantity")
      if (stack = stacks[signature]) && stack["quantity"] + item["quantity"] <= 1_000_000
        stack["quantity"] += item["quantity"]
      elsif stack
        result << item
      else
        stacks[signature] = item.deep_dup
        result << stacks[signature]
      end
    end
  end

  def self.build(id:, name:, origin:, item: {}, weapon_choice: false, quantity: 1)
    { "id" => id, "name" => name, "origin" => origin, "quantity" => quantity, "quality" => item.fetch("quality", 3),
      "notes" => "", "scarcity" => item["scarcity"], "traits" => item.fetch("traits", []), "weapon_choice" => weapon_choice,
      "description" => item.fetch("description", ""), "effects" => item.fetch("effects", ""), "proposal_id" => item["proposal_id"] }
  end
end
