module InitialExtraEquipment
  extend ActiveSupport::Concern

  included do
    validate :validate_extra_equipment
    validate :validate_initial_artifact
  end

  def initial_extra_equipment
    Array(initial_extra_equipment_keys).filter_map { |key| CommonEquipment::CATALOG[key] }
  end

  def initial_artifact
    InitialArtifact::CATALOG[initial_artifact_key]
  end

  def relic?
    Array(characteristic_keys).include?("reliquia")
  end

  private

  def validate_initial_artifact
    return if initial_artifact_key.blank?
    unless initial_artifact
      errors.add(:initial_artifact_key, "contém um artefato desconhecido.")
      return
    end
    if Array(initial_extra_equipment_keys).any?
      errors.add(:base, "Escolha um artefato OU até três equipamentos comuns extras.")
    end
    return unless creation_in_progress_or_finishing?

    campaign = campaign_membership&.campaign
    unless campaign&.initial_equipment_extras_allowed?
      errors.add(:base, "O mestre não autorizou um artefato inicial extra.")
      return
    end
    limit = campaign.initial_equipment_scarcity_limit
    if !relic? && (limit.nil? || initial_artifact["scarcity"] > limit)
      errors.add(:base, "O artefato deve respeitar o teto de Escassez do mestre, salvo Relíquia.")
    end
  end

  def validate_extra_equipment
    keys = initial_extra_equipment_keys
    unless keys.is_a?(Array) && keys.all? { |key| key.is_a?(String) && CommonEquipment::CATALOG.key?(key) }
      errors.add(:initial_extra_equipment_keys, "contém um equipamento desconhecido.")
      return
    end
    errors.add(:base, "Escolha no máximo três equipamentos extras.") if keys.size > 3
    return unless creation_in_progress_or_finishing? && keys.any?

    campaign = campaign_membership&.campaign
    unless campaign&.initial_equipment_extras_allowed?
      errors.add(:base, "O mestre não autorizou equipamentos extras.")
      return
    end
    limit = campaign.initial_equipment_scarcity_limit
    if limit.nil? || initial_extra_equipment.any? { |item| item["scarcity"] > limit }
      errors.add(:base, "Os equipamentos extras devem respeitar o teto de Escassez do mestre.")
    end
  end
end
