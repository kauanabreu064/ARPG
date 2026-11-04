class CharacterSheet < ApplicationRecord
  has_one_attached :portrait
  after_save :grant_late_arrival_assets, if: -> { saved_change_to_creation_completed? && creation_completed? && campaign_membership.joined_after_start? }
  validate do
    if completing_creation? && campaign_membership.joined_after_start? && !LateArrivalSetup.find_by(campaign_membership_id: campaign_membership_id)&.confirmed?
      errors.add(:base, "Aguarde a confirmação dos ajustes de entrada pelo mestre, mesmo que sejam zero XP e nenhum equipamento.")
    end
  end

  def grant_late_arrival_assets
    GrantLateArrivalAssets.call(self)
  end

  def draft_revision
    Digest::SHA256.hexdigest(JSON.generate(CharacterSheetSnapshot.canonical(
      attributes.merge("purpose_versions" => personal_purposes.select(&:persisted?).sort_by(&:id).map { |purpose| purpose.attributes })
    )))
  end

  include AssimilatedCharacter
  include ManualAptitudes
  include InitialAptitudeAdvancement
  include CharacterInventory
  include CampaignProgression
  include Characteristics
  include InitialExtraEquipment
  validates :initial_equipment_package,
            inclusion: { in: InitialEquipmentPackage::CATALOG.keys }, allow_blank: true
  validates :initial_equipment_package, presence: true, if: :completing_creation?

  def equipment_package
    InitialEquipmentPackage::CATALOG[initial_equipment_package]
  end

  has_many :equipment_proposals
  has_many :shop_purchases
  has_many :shop_characteristic_requests
  has_many :history_entries, class_name: "CharacterSheetHistoryEntry"

  def display_characteristics
    all_characteristic_keys.map do |key|
      entry = Characteristic::CATALOG.fetch(key)
      { "name" => entry.fetch("name"), "cost" => entry.fetch("cost"),
        "sense" => key == "sentido_agucado" ? Characteristic::SENSES[keen_sense] : nil }
    end
  end

  belongs_to :campaign_membership
  has_many :personal_purposes, dependent: :destroy
  accepts_nested_attributes_for :personal_purposes,
                              reject_if: :all_blank

  enum :generation, {
    pre_collapse: 0,
    collapse: 1,
    post_collapse: 2
  }, validate: { allow_nil: true }

  before_validation :initialize_resources_on_completion, if: :completing_creation?
  # Validações gerais dos Instintos
  validates :influence, :perception, :potency, :reaction, :resolution, :sagacity,
            inclusion: { in: 1..5 }

  # Validações gerais dos Conhecimentos e Práticas
  validates :biology, :erudition, :engineering, :geography, :medicine, :security,
            :weapons, :athletics, :expression, :stealth, :manufacturing, :survival,
            inclusion: { in: 0..5 }

  # Cabo de Guerra
  validates :determination_level, :assimilation_level,
            inclusion: { in: 0..10 }

  # Experiência
  validates :experience_points,
            numericality: { greater_than_or_equal_to: 0 }

  validates :health_points, :determination_points, :assimilation_points,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 },
            on: :resource_update

  # Saúde
  validates :health_points,
            numericality: { greater_than_or_equal_to: 0 },
            allow_nil: true

  validates :determination_points,
            numericality: { greater_than_or_equal_to: 0 },
            allow_nil: true

  validates :assimilation_points,
            numericality: { greater_than_or_equal_to: 0 },
            allow_nil: true

  # Validações customizadas
  validate :cabo_de_guerra_total

  validate :instinct_creation_limits,
           if: :creation_in_progress_or_finishing?

  validate :instinct_total_on_completion

  validate :knowledge_practice_creation_limits,
          if: :creation_in_progress_or_finishing?

  validate :knowledge_practice_creation_total,
          if: :completing_creation?

  validate :health_points_within_maximum

  validate :determination_points_within_maximum

  validate :assimilation_points_within_maximum

  validates :generation, presence: true, if: :completing_creation?

  validates :name, presence: true, if: :completing_creation?

  validates :age,
          numericality: { greater_than_or_equal_to: 0 },
          if: :completing_creation?

  validates :significant_event, presence: true, if: :completing_creation?

  validates :occupation, presence: true, if: :completing_creation?

  validate :personal_purposes_creation_limit,
          if: :creation_in_progress_or_finishing?

  validate :personal_purposes_total_on_completion,
          if: :completing_creation?

  # Saúde calculada
  def health_per_level
    1 + aptitude_value("potency") + aptitude_value("resolution") + mutation_bonus("health_per_level")
  end

  def maximum_health
    health_per_level * 6
  end

  def adjust_health_for_potency(previous_value)
    return if health_points.nil?

    gain = [ aptitude_value("potency") - previous_value, 0 ].max * 6
    self.health_points = [ health_points + gain, maximum_health ].min
  end

  def health_level
    return 0 if health_points.nil? || health_points <= 0

    (health_points.to_f / health_per_level).ceil
  end

  def health_status
    {
      6 => "Saudável",
      5 => "Escoriação",
      4 => "Laceração",
      3 => "Ferimentos",
      2 => "Debilitação",
      1 => "Incapacitação",
      0 => "Morto"
    }[health_level]
  end

  private

  def determination_points_within_maximum
      return if determination_points.nil? || determination_level.nil?
      return if determination_points <= determination_level

      errors.add(
        :determination_points,
        "não pode ser maior que o Nível de Determinação"
      )
  end

  def assimilation_points_within_maximum
      return if assimilation_points.nil? || assimilation_level.nil?
      return if assimilation_points <= assimilation_level

      errors.add(
        :assimilation_points,
        "não pode ser maior que o Nível de Assimilação"
      )
  end

  def knowledge_practice_creation_total
    return if knowledge_and_practice_values.any?(&:nil?)
    return if knowledge_and_practice_values.sum == 7

    errors.add(
      :base,
      "Conhecimentos e Práticas devem somar 7 pontos na distribuição inicial"
    )
  end

  def knowledge_practice_creation_limits
    return unless knowledge_and_practice_values.compact.any? { |value| value > 2 }

    errors.add(
      :base,
      "Durante a distribuição inicial, Conhecimentos e Práticas não podem ser maiores que 2"
    )
  end

  def cabo_de_guerra_total
    return if determination_level.nil? || assimilation_level.nil?
    return if determination_level + assimilation_level == 10

    errors.add(
      :base,
      "Determinação e Assimilação devem somar 10"
    )
  end

  def initialize_resources_on_completion
    self.health_points = maximum_health if potency.present? && resolution.present?
    self.determination_points = determination_level
    self.assimilation_points = assimilation_level
  end

  def instinct_creation_limits
    if instinct_values.compact.any? { |value| value > 3 }
      errors.add(
        :base,
        "Durante a criação, nenhum Instinto pode ser maior que 3"
      )
    end
  end

  def creation_in_progress_or_finishing?
    !creation_completed? ||
      (will_save_change_to_creation_completed? && creation_completed?)
  end

  def instinct_total_on_completion
    return unless will_save_change_to_creation_completed? && creation_completed?

    return if instinct_values.any?(&:nil?)

    errors.add(:base, "Os Instintos devem somar 9") unless instinct_values.sum == 9
  end

  def health_points_within_maximum
    return if health_points.nil? || potency.nil? || resolution.nil?
    return if health_points <= maximum_health

    errors.add(
      :health_points,
      "não pode ser maior que a Saúde máxima"
    )
  end

  def completing_creation?
    will_save_change_to_creation_completed? && creation_completed?
  end

  def instinct_values
    [ influence, perception, potency, reaction, resolution, sagacity ]
  end

  def knowledge_and_practice_values
    [
      biology,
      erudition,
      engineering,
      geography,
      medicine,
      security,
      weapons,
      athletics,
      expression,
      stealth,
      manufacturing,
      survival
    ]
  end

  def personal_purposes_creation_limit
    return if personal_purposes.size <= 2

    errors.add(
      :base,
      "A ficha não pode possuir mais de 2 propósitos pessoais durante a criação"
    )
  end

  def personal_purposes_total_on_completion
    return if personal_purposes.count { |purpose| purpose.description.present? } == 2

    errors.add(
      :base,
      "A ficha deve possuir exatamente 2 propósitos pessoais"
    )
  end
end
