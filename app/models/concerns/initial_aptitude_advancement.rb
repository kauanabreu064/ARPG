module InitialAptitudeAdvancement
  extend ActiveSupport::Concern

  APTITUDES = %w[biology erudition engineering geography medicine security weapons athletics expression stealth manufacturing survival].freeze

  included do
    validate :validate_initial_aptitude_upgrades
  end

  def aptitude_value(attribute)
    unadjusted_aptitude_value(attribute) + aptitude_adjustment(attribute)
  end

  def unadjusted_aptitude_value(attribute)
    base = public_send(attribute)
    return base.to_i + mutation_bonus(attribute) unless APTITUDES.include?(attribute.to_s)

    base.to_i + aptitude_upgrade_count(attribute).to_i + campaign_upgrade_count(attribute) + mutation_bonus(attribute)
  end

  def aptitude_upgrades_cost
    return 0 unless initial_aptitude_upgrades.is_a?(Hash)

    APTITUDES.sum do |attribute|
      count = aptitude_upgrade_count(attribute)
      next 0 unless count && count.between?(0, 5)

      base = public_send(attribute).to_i
      (1..count).sum { |step| 2 * (base + step) }
    end
  end

  def aptitude_upgrade_count(attribute)
    return unless initial_aptitude_upgrades.is_a?(Hash)

    value = initial_aptitude_upgrades.fetch(attribute.to_s, 0)
    return value if value.is_a?(Integer)
    return 0 if value == ""
    value.to_i if value.is_a?(String) && value.match?(/\A[0-5]\z/)
  end

  private

  def validate_initial_aptitude_upgrades
    unless initial_aptitude_upgrades.is_a?(Hash) && (initial_aptitude_upgrades.keys - APTITUDES).empty?
      errors.add(:initial_aptitude_upgrades, "aceita somente Conhecimentos e Práticas.")
      return
    end
    APTITUDES.each do |attribute|
      count = aptitude_upgrade_count(attribute)
      unless count && count.between?(0, 5) && (unadjusted_aptitude_value(attribute) - mutation_bonus(attribute)).between?(0, 5)
        errors.add(:initial_aptitude_upgrades, "deve ter aumentos inteiros não negativos e nível final até 5.")
      end
    end
    if creation_in_progress_or_finishing? && characteristics_cost + aptitude_upgrades_cost > 7
      errors.add(:base, "Características e melhorias devem respeitar os 7 pontos de experiência iniciais.")
    end
  end
end
