class AssimilationEvent < ApplicationRecord
  LEVEL_FIELDS = %w[determination_level assimilation_level determination_points assimilation_points].freeze
  STATES = { "awaiting_roll" => "Aguardando resultado físico", "awaiting_cards" => "Aguardando cartas físicas",
    "shopping" => "Escolhendo mutações", "completed" => "Concluído", "cancelled" => "Cancelado", "reverted" => "Revertido pelo histórico" }.freeze
  belongs_to :character_sheet
  belongs_to :started_by, class_name: "User"
  has_many :acquired_mutations
  enum :kind, { initial: 0, advancement: 1 }, validate: true
  enum :status, { awaiting_roll: 0, awaiting_cards: 1, shopping: 2, completed: 3, cancelled: 4, reverted: 5 }
  validates :level, inclusion: { in: 1..10 }
  validates :request_token, format: { with: /\A[0-9a-f-]{36}\z/i }

  def revision
    Digest::SHA256.hexdigest(JSON.generate(CharacterSheetSnapshot.canonical(attributes)))
  end

  def remaining
    %w[A B C].to_h { |key| [ key, symbols.fetch(key, 0) - spent.fetch(key, 0) ] }
  end

  def available_mutations
    cards.values.flatten.uniq.flat_map { |key| AssimilationCatalog::CARDS.fetch(key).fetch("mutations") }
  end
end
