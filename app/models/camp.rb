class Camp < ApplicationRecord
  BASE_FIELDS = %w[name location population population_capacity reserves_capacity mobility defense morale belligerence].freeze
  FIELD_LABELS = { "name" => "Nome da base", "location" => "Localização", "population" => "População atual",
    "population_capacity" => "Capacidade de População", "reserves_capacity" => "Capacidade de Reservas",
    "mobility" => "Mobilidade", "defense" => "Defesa", "morale" => "Moral", "belligerence" => "Beligerância" }.freeze
  RESOURCE_LABELS = { "water" => "Água", "plants" => "Plantas", "animals" => "Animais", "wood" => "Madeira",
    "minerals" => "Minerais", "biomass" => "Biomassa", "food" => "Alimento", "clothing" => "Vestuário",
    "ammunition" => "Munição", "fuel" => "Combustível", "medicine" => "Medicamento", "building_material" => "Material de Construção" }.freeze

  attribute :resources, default: -> { RESOURCE_LABELS.keys.index_with { 0 } }

  belongs_to :campaign
  has_many :camp_npcs, dependent: :destroy
  has_many :history_entries, class_name: "CampHistoryEntry", dependent: :destroy
  validates :name, presence: true, length: { maximum: 200 }
  validates :location, length: { maximum: 500 }
  validates :notes, length: { maximum: 4000 }
  validates :population, :population_capacity, :reserves_capacity, :mobility,
    numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2_147_483_647 }, allow_nil: true
  validates :defense, :morale, :belligerence,
    numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 6 }, allow_nil: true
  validate :validate_resources

  def snapshot
    { "base" => attributes.slice(*BASE_FIELDS), "resources" => resources.deep_dup, "notes" => notes,
      "npcs" => persisted? ? camp_npcs.order(:id).includes(:camp_npc_requests).map(&:snapshot) : [] }.as_json
  end

  def revision
    Digest::SHA256.hexdigest(JSON.generate(CharacterSheetSnapshot.canonical(snapshot)))
  end

  def reserves_total
    resources.values.sum
  end

  private

  def validate_resources
    valid = resources.is_a?(Hash) && (resources.keys - RESOURCE_LABELS.keys).empty? && resources.values.all? do |value|
      value.is_a?(Integer) && value.between?(0, 2_147_483_647)
    end
    errors.add(:resources, "devem conter níveis inteiros não negativos dos recursos listados.") unless valid
  end
end
