module CampaignProgression
  extend ActiveSupport::Concern

  included do
    validate :validate_campaign_progression
  end

  def all_characteristic_keys
    Array(characteristic_keys) + Array(campaign_characteristic_keys)
  end

  def campaign_upgrade_count(attribute)
    return 0 unless campaign_aptitude_upgrades.is_a?(Hash)

    value = campaign_aptitude_upgrades.fetch(attribute.to_s, 0)
    value.is_a?(Integer) ? value : 0
  end

  private

  def validate_campaign_progression
    unless campaign_aptitude_upgrades.is_a?(Hash) &&
        (campaign_aptitude_upgrades.keys - InitialAptitudeAdvancement::APTITUDES).empty? &&
        campaign_aptitude_upgrades.values.all? { |value| value.is_a?(Integer) && value.between?(0, 5) }
      errors.add(:campaign_aptitude_upgrades, "deve conter aumentos válidos de Conhecimentos ou Práticas.")
    end
    if creation_in_progress_or_finishing? &&
        (campaign_aptitude_upgrades != {} || campaign_characteristic_keys != [])
      errors.add(:base, "Investimentos da campanha não pertencem à criação inicial.")
    end
    if Array(campaign_characteristic_keys).include?("estagio_avancado")
      errors.add(:base, "Estágio Avançado só pode ser escolhido na criação inicial.")
    end
  end
end
