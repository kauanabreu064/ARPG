module ManualAptitudes
  extend ActiveSupport::Concern
  INSTINCTS = %w[influence perception potency reaction resolution sagacity].freeze
  ATTRIBUTES = (INSTINCTS + InitialAptitudeAdvancement::APTITUDES).freeze

  included do
    validate :validate_manual_aptitudes
  end

  def aptitude_adjustment(attribute)
    value = manual_aptitude_adjustments.is_a?(Hash) ? manual_aptitude_adjustments.fetch(attribute.to_s, 0) : 0
    value.is_a?(Integer) ? value : 0
  end

  def aptitude_minimum(attribute)
    INSTINCTS.include?(attribute.to_s) ? 1 : 0
  end

  def aptitude_maximum(attribute)
    5 + mutation_bonus(attribute)
  end

  private

  def validate_manual_aptitudes
    valid = manual_aptitude_adjustments.is_a?(Hash) && (manual_aptitude_adjustments.keys - ATTRIBUTES).empty? &&
      manual_aptitude_adjustments.values.all? { |value| value.is_a?(Integer) }
    unless valid
      errors.add(:manual_aptitude_adjustments, "contém ajustes inválidos.")
      return
    end
    if creation_in_progress_or_finishing? && manual_aptitude_adjustments.any?
      errors.add(:manual_aptitude_adjustments, "só estão disponíveis após concluir a ficha.")
    end
    manual_aptitude_adjustments.each_key do |attribute|
      unless aptitude_value(attribute).between?(aptitude_minimum(attribute), aptitude_maximum(attribute))
        errors.add(:manual_aptitude_adjustments, "de #{Characteristic::ATTRIBUTE_LABELS.fetch(attribute)} deve respeitar os limites da aptidão.")
      end
    end
  end
end
