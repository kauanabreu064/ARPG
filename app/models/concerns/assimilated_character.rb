module AssimilatedCharacter
  extend ActiveSupport::Concern
  included do
    has_many :assimilation_events
    has_many :acquired_mutations
    before_save :remember_initial_assimilation_level, if: :completing_creation?
    validates :assimilation_pressure, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2_147_483_647 }
    validate do
      allowed = InitialAptitudeAdvancement::APTITUDES + %w[influence perception potency reaction resolution sagacity health_per_level]
      unless mutation_bonuses.is_a?(Hash) && (mutation_bonuses.keys - allowed).empty? && mutation_bonuses.values.all? { |value| value.is_a?(Integer) && value >= 0 }
        errors.add(:mutation_bonuses, "contém aumentos inválidos.")
      end
    end
  end

  def mutation_bonus(attribute)
    value = mutation_bonuses.is_a?(Hash) ? mutation_bonuses.fetch(attribute.to_s, 0) : 0
    value.is_a?(Integer) ? value : 0
  end

  private

  def remember_initial_assimilation_level
    self.initial_assimilation_level ||= assimilation_level
  end
end
