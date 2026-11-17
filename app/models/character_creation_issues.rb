# Traduz os erros de validação da ficha em pendências agrupadas pelas etapas do assistente.
# Só muda a apresentação: as validações continuam sendo as do modelo.
class CharacterCreationIssues
  STEPS = [ "Identidade", "Propósitos", "Instintos", "Conhecimentos", "Práticas", "Cabo de Guerra", "Investimentos", "Equipamentos" ].freeze
  Issue = Struct.new(:step, :field, :message, :kind, keyword_init: true)

  LABELS = {
    "name" => "Nome", "occupation" => "Ocupação", "age" => "Idade", "generation" => "Geração",
    "significant_event" => "O que marcou sua vida", "determination_level" => "Determinação",
    "assimilation_level" => "Assimilação", "determination_points" => "Pontos de Determinação",
    "assimilation_points" => "Pontos de Assimilação", "health_points" => "Pontos de Saúde",
    "initial_equipment_package" => "Pacote de equipamentos", "initial_extra_equipment_keys" => "Equipamentos extras",
    "initial_artifact_key" => "Artefato inicial", "characteristic_keys" => "Características",
    "keen_sense" => "Sentido Aguçado", "initial_aptitude_upgrades" => "Melhorias de aptidões",
    "personal_purposes" => "Propósitos pessoais", "personal_purposes.description" => "Propósito pessoal"
  }.freeze

  INSTINCTS = %w[influence perception potency reaction resolution sagacity].freeze
  KNOWLEDGE = %w[biology erudition engineering geography medicine security].freeze
  PRACTICES = %w[weapons athletics expression stealth manufacturing survival].freeze

  def self.for(sheet) = new(sheet).issues

  # Pendências agrupadas na ordem do assistente: [[etapa, [Issue, ...]], ...]
  def self.grouped(sheet)
    issues = self.for(sheet)
    STEPS.filter_map { |step| (list = issues.select { |issue| issue.step == step }).any? ? [ step, list ] : nil }
  end

  def initialize(sheet)
    @sheet = sheet
  end

  def issues
    @sheet.errors.map { |error| build(error) }.uniq { |issue| [ issue.step, issue.field, issue.message ] }
  end

  private

  def build(error)
    attribute = error.attribute.to_s
    Issue.new(step: step_for(attribute, error), field: field_for(attribute), message: message_for(attribute, error), kind: (error.type.is_a?(Symbol) ? error.type.to_s : "custom"))
  end

  def step_for(attribute, error)
    case attribute
    when "name", "occupation", "age", "generation", "significant_event" then "Identidade"
    when "personal_purposes", "personal_purposes.description" then "Propósitos"
    when *INSTINCTS then "Instintos"
    when *KNOWLEDGE then "Conhecimentos"
    when *PRACTICES then "Práticas"
    when "determination_level", "assimilation_level", "determination_points", "assimilation_points", "health_points" then "Cabo de Guerra"
    when "characteristic_keys", "keen_sense", "initial_aptitude_upgrades" then "Investimentos"
    when "initial_equipment_package", "initial_extra_equipment_keys", "initial_artifact_key" then "Equipamentos"
    else base_step(error.message.to_s)
    end
  end

  def base_step(text)
    case text
    when /Instinto/ then "Instintos"
    when /Conhecimentos e Práticas/ then "Conhecimentos"
    when /Determinação e Assimilação/ then "Cabo de Guerra"
    when /propósitos pessoais/ then "Propósitos"
    when /Requisitos|Características|experiência/ then "Investimentos"
    when /artefato|equipamento|Escassez/i then "Equipamentos"
    else "Equipamentos"
    end
  end

  # Campo do formulário a destacar (nil quando a pendência é do conjunto da etapa).
  def field_for(attribute)
    return "purposes" if attribute.start_with?("personal_purposes")
    return attribute if (INSTINCTS + KNOWLEDGE + PRACTICES + %w[name occupation age generation significant_event determination_level assimilation_level initial_equipment_package initial_artifact_key]).include?(attribute)
    nil
  end

  def label_for(attribute)
    LABELS[attribute] || Characteristic::ATTRIBUTE_LABELS[attribute] || (INSTINCTS.include?(attribute) ? Characteristic::ATTRIBUTE_LABELS[attribute] : nil) || attribute.humanize
  end

  def message_for(attribute, error)
    return error.message.to_s if attribute == "base"
    label = label_for(attribute)
    case error.type
    when :blank then "#{label}: preencha este campo."
    when :not_a_number then "#{label}: informe um número."
    when :inclusion then range_message(label, error)
    when :greater_than_or_equal_to then "#{label}: o mínimo é #{error.options[:count]}."
    when :less_than_or_equal_to then "#{label}: o máximo é #{error.options[:count]}."
    when :greater_than then "#{label}: informe um valor maior que #{error.options[:count]}."
    when :less_than then "#{label}: informe um valor menor que #{error.options[:count]}."
    when :invalid then "#{label}: o valor informado não é válido."
    when :too_long then "#{label}: o texto está longo demais."
    when :too_short then "#{label}: o texto está curto demais."
    else
      text = error.message.to_s
      text.match?(/\A[a-z]/) || text.match?(/\Anão|\Ade |\Adeve|\Acontém|\Aaceita|\Asó /) ? "#{label} #{text}" : text
    end
  end

  def range_message(label, error)
    if INSTINCTS.include?(error.attribute.to_s)
      "#{label}: escolha um valor de 1 a 5."
    elsif (KNOWLEDGE + PRACTICES).include?(error.attribute.to_s)
      "#{label}: escolha um valor de 0 a 5."
    else
      "#{label}: escolha uma opção válida."
    end
  end
end
