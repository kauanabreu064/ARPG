class Characteristic
  CATALOG = JSON.parse(Rails.root.join("config/characteristics.json").read).freeze
  DESCRIPTIONS = JSON.parse(Rails.root.join("config/characteristic_descriptions.json").read).transform_values do |entry|
    entry.merge("description" => RuleSymbols.text(entry.fetch("description")))
  end.freeze
  SENSES = { "vision" => "Visão", "hearing" => "Audição", "touch" => "Tato", "taste" => "Paladar", "smell" => "Olfato" }.freeze
  ATTRIBUTE_LABELS = {
    "influence" => "Influência", "perception" => "Percepção", "potency" => "Potência",
    "reaction" => "Reação", "resolution" => "Resolução", "sagacity" => "Sagacidade",
    "security" => "Segurança", "biology" => "Biologia", "geography" => "Geografia", "athletics" => "Atletismo",
    "stealth" => "Furtividade", "expression" => "Expressão", "survival" => "Sobrevivência",
    "engineering" => "Engenharia", "erudition" => "Erudição", "medicine" => "Medicina",
    "assimilation_level" => "Assimilação", "manufacturing" => "Manufatura", "weapons" => "Armas"
  }.freeze

  def self.eligible?(key, sheet)
    entry = CATALOG[key]
    entry && entry["requirements"].any? do |requirements|
      requirements.all? { |attribute, minimum| sheet.aptitude_value(attribute).to_i >= minimum }
    end
  end

  def self.requirement_text(entry)
    alternatives = entry["requirements"].map do |requirements|
      requirements.map { |attribute, minimum| "#{ATTRIBUTE_LABELS.fetch(attribute)} #{minimum}+" }.join(" e ")
    end
    alternatives.all?(&:blank?) ? "Sem requisito de atributo" : alternatives.join(" ou ")
  end
end
