class AssimilationCatalog
  CARDS = JSON.parse(Rails.root.join("config/assimilation_cards.json").read).freeze
  CATEGORIES = { "F" => "Evolutivas — Copas", "G" => "Adaptativas — Ouros", "H" => "Inoportunas — Espadas", "I" => "Singulares — Paus" }.freeze
  ART = (YAML.safe_load_file(Rails.root.join("config/mutation_art.yml")) || {}).freeze
  MUTATIONS = CARDS.flat_map { |card, entry| entry.fetch("mutations").map { |mutation| [ mutation.fetch("key"), mutation.merge("card" => card, "card_name" => entry.fetch("name")) ] } }.to_h.freeze
  # Ilustração opcional da mutação (config/mutation_art.yml); nil quando não há arte ou o arquivo não existe.
  def self.art(key)
    path = ART[key.to_s]
    path if path.present? && Rails.root.join("app/assets/images", path).file?
  end

  # Arte original do Aspecto (app/assets/images/cards/<carta>.webp), compartilhada por todas as suas mutações.
  def self.card_art(card_key)
    path = "cards/#{card_key}.webp"
    path if card_key.present? && Rails.root.join("app/assets/images", path).file?
  end

  # Só o assunto da arte do Aspecto, com fundo transparente: a "Carta viva" desenha a mutação entre a arte e ele.
  # Paisagens e texturas de fundo inteiro não têm recorte.
  def self.card_cut(card_key)
    path = "cards/cut/#{card_key}.webp"
    path if card_key.present? && Rails.root.join("app/assets/images", path).file?
  end

  def self.visual_palette(reference)
    return "94 164 199" if reference&.fetch("card", "").to_s.end_with?("H")

    name = reference&.fetch("card_name", "").to_s.downcase
    case name
    when /bosque|veget|flor|fung|simbio/ then "113 166 125"
    when /sensitiv|psíqu|mental|oníric/ then "167 130 198"
    when /ígnea|fogo|térmic/ then "208 134 91"
    when /gélid|aquát|frio/ then "108 169 199"
    when /elétric/ then "204 187 112"
    when /anatôm|muscul|atrofi|sangu/ then "193 111 128"
    else
      { "F" => "139 171 143", "G" => "194 163 103", "H" => "168 111 133", "I" => "149 132 190" }.fetch(reference&.fetch("card", "").to_s.last, "149 132 190")
    end
  end

  def self.display_description(mutation, symbols = false)
    description = if mutation["name"] == "Sensibilidade" && mutation["card_name"] == "Assimilação Sensitiva"
      MUTATIONS.fetch("AF:1").fetch("description")
    elsif mutation["name"] == "Rigidez Articular" && mutation["card_name"] == "Assimilação Atrofiante"
      MUTATIONS.fetch("AH:2").fetch("description")
    else
      mutation["description"]
    end
    RuleSymbols.text(description, symbols: symbols)
  end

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
