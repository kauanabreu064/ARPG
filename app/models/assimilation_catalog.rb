class AssimilationCatalog
  CARDS = JSON.parse(Rails.root.join("config/assimilation_cards.json").read).freeze
  CATEGORIES = { "F" => "Evolutivas — Copas", "G" => "Adaptativas — Ouros", "H" => "Inoportunas — Espadas", "I" => "Singulares — Paus" }.freeze
  MUTATIONS = CARDS.flat_map { |card, entry| entry.fetch("mutations").map { |mutation| [ mutation.fetch("key"), mutation.merge("card" => card, "card_name" => entry.fetch("name")) ] } }.to_h.freeze
  # Symbols on conventional dice, as listed in the rulebook (p. 43).
  D10 = [ "", "", "C", "C", "BC", "A", "AA", "AB", "ABC", "AAC" ].freeze
  D12 = (D10 + %w[ABBC CC]).freeze

  def self.possible_totals?(level, totals)
    return false unless totals.values.all? { |value| value.is_a?(Integer) && value.between?(0, 2 * (level + 1)) }
    states = D10.map { |face| %w[A B C].map { |key| face.count(key) } }.uniq
    level.times do
      states = states.flat_map do |state|
        D12.filter_map do |face|
          next_state = state.each_with_index.map { |value, index| value + face.count(%w[A B C][index]) }
          next_state if next_state.each_with_index.all? { |value, index| value <= totals.fetch(%w[A B C][index]) }
        end
      end.uniq
    end
    states.include?(%w[A B C].map { |key| totals.fetch(key) })
  end
end
