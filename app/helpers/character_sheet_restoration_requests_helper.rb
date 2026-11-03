module CharacterSheetRestorationRequestsHelper
  LABELS = {
    "manual_aptitude_adjustments" => "Ajustes de aptidões por efeitos",
    "late_arrival_bonus_applied" => "Adicionais de entrada entregues",
    "health_per_level" => "Saúde por nível", "mutation_bonuses" => "Aumentos de mutações", "assimilation_pressure" => "Pressão acumulada",
    "initial_assimilation_level" => "Nível inicial de Assimilação",
    "inventory_items" => "Inventário",
    "name" => "Nome", "age" => "Idade", "generation" => "Geração", "occupation" => "Ocupação",
    "significant_event" => "Evento significativo", "health_points" => "Saúde atual",
    "determination_points" => "Determinação atual", "assimilation_points" => "Assimilação atual",
    "determination_level" => "Nível de Determinação", "assimilation_level" => "Nível de Assimilação",
    "experience_points" => "Experiência", "characteristic_keys" => "Características",
    "keen_sense" => "Sentido escolhido", "initial_equipment_package" => "Pacote inicial",
    "initial_artifact_key" => "Artefato inicial", "initial_extra_equipment_keys" => "Equipamentos extras",
    "initial_aptitude_upgrades" => "Melhorias iniciais", "personal_purposes" => "Propósitos pessoais",
    "campaign_aptitude_upgrades" => "Melhorias da campanha", "campaign_characteristic_keys" => "Características da campanha",
    "creation_completed" => "Criação concluída", "advanced_stage_approved" => "Estágio Avançado aprovado",
    "advanced_stage_applied" => "Estágio Avançado aplicado"
  }.freeze

  def restoration_status(request)
    { "pending" => "Pendente", "approved" => "Aprovado", "rejected" => "Rejeitado" }.fetch(request.status)
  end

  def restoration_label(attribute)
    LABELS[attribute] || Characteristic::ATTRIBUTE_LABELS[attribute] || attribute.humanize
  end

  def restoration_value(attribute, value)
    return "Não informado" if value.nil?
    return value ? "Sim" : "Não" if value == true || value == false

    case attribute
    when "characteristic_keys", "campaign_characteristic_keys"
      value.map { |key| Characteristic::CATALOG.dig(key, "name") || key }.join(", ")
    when "initial_extra_equipment_keys"
      value.map { |key| CommonEquipment::CATALOG.dig(key, "name") || key }.join(", ")
    when "initial_equipment_package" then InitialEquipmentPackage::CATALOG.dig(value, "name") || value
    when "initial_artifact_key" then InitialArtifact::CATALOG.dig(value, "name") || value
    when "keen_sense" then Characteristic::SENSES[value] || value
    when "generation" then { "pre_collapse" => "Pré-Colapso", "collapse" => "Colapso", "post_collapse" => "Pós-Colapso" }[value] || value
    when "initial_aptitude_upgrades", "campaign_aptitude_upgrades", "mutation_bonuses"
      value.map { |key, count| "#{restoration_label(key)}: +#{count}" }.join(", ")
    when "manual_aptitude_adjustments"
      value.map { |key, count| "#{restoration_label(key)}: #{count.positive? ? '+' : ''}#{count}" }.join(", ")
    when "inventory_items"
      value.map { |item| "#{item.fetch('quantity')} × #{item.fetch('name')} (#{InventoryCatalog::QUALITY.fetch(item.fetch('quality'))}) — #{item.fetch('notes')}" }.join("; ")
    when "personal_purposes" then value.join("; ")
    else value.to_s
    end.presence || "Nenhum"
  end
end
