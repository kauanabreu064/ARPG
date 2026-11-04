module Characteristics
  extend ActiveSupport::Concern

  included do
    before_validation :approve_creation_advanced_stage, if: :creation_in_progress_or_finishing?
    before_validation :apply_advanced_stage, if: :completing_creation?
    before_validation :calculate_creation_experience, if: :creation_in_progress_or_finishing?
    validate :validate_characteristics
  end

  def characteristics_cost
    Array(characteristic_keys).sum { |key| Characteristic::CATALOG.dig(key, "cost").to_i }
  end

  private

  def approve_creation_advanced_stage
    self.advanced_stage_approved = Array(characteristic_keys).include?("estagio_avancado")
  end

  def apply_advanced_stage
    return unless Array(characteristic_keys).include?("estagio_avancado") && advanced_stage_approved? && !advanced_stage_applied?
    return if assimilation_level.nil? || determination_level.nil?

    self.assimilation_level += 1
    self.determination_level -= 1
    self.advanced_stage_applied = true
  end

  def calculate_creation_experience
    self.experience_points = 7 - characteristics_cost - aptitude_upgrades_cost
  end

  def validate_characteristics
    unless [ characteristic_keys, campaign_characteristic_keys ].all? { |keys| keys.is_a?(Array) && keys.all? { |key| key.is_a?(String) && Characteristic::CATALOG.key?(key) } }
      errors.add(:characteristic_keys, "contém uma característica desconhecida.")
      return
    end
    if all_characteristic_keys.uniq.size != all_characteristic_keys.size
      errors.add(:characteristic_keys, "não pode conter características repetidas.")
    end
    all_characteristic_keys.each do |key|
      unless Characteristic.eligible?(key, self)
        errors.add(:base, "Requisitos não atendidos: #{Characteristic::CATALOG[key]["name"]}.")
      end
    end
    if all_characteristic_keys.include?("sentido_agucado") && !Characteristic::SENSES.key?(keen_sense)
      errors.add(:keen_sense, "deve ser escolhido para Sentido Aguçado.")
    end
    if creation_in_progress_or_finishing? && characteristics_cost > 7
      errors.add(:base, "As Características não podem custar mais de 7 pontos de experiência iniciais.")
    end
  end
end
