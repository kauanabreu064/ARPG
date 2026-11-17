# Prévia (sem gravar nada) de um ajuste de Saúde, Determinação ou Assimilação, calculada com o próprio modelo da ficha:
# mesmos limites, mesma validação e mesma condição física que a atualização real. O modal só exibe o que isto devolve.
class ResourcePreview
  LABELS = { "health_points" => "Saúde", "determination_points" => "Determinação", "assimilation_points" => "Assimilação" }.freeze

  def self.call(sheet:, resource:, delta:)
    return { error: "Recurso inválido." } unless UpdateCharacterSheetResources::ATTRIBUTES.include?(resource)

    current = sheet.public_send(resource)
    return { error: "Defina o valor atual antes de ajustar este recurso." } if current.nil?

    delta = delta.to_i
    target = current + delta
    target = [ target, 0 ].max if resource == "health_points"
    candidate = CharacterSheet.find(sheet.id)
    candidate.assign_attributes(resource => target)
    valid = candidate.valid?(:resource_update)
    health = resource == "health_points"
    maximum = case resource
    when "health_points" then sheet.maximum_health
    when "determination_points" then sheet.determination_level
    else sheet.assimilation_level
    end
    result = {
      resource: resource, label: LABELS.fetch(resource), current: current, maximum: maximum, target: target, delta: delta,
      level: health ? nil : (resource == "determination_points" ? sheet.determination_level : sheet.assimilation_level),
      per_level: health ? sheet.health_per_level : nil,
      valid: valid && delta != 0, error: (valid ? nil : friendly_error(target, maximum, candidate)),
      condition_before: health ? sheet.health_status : nil, condition_after: health ? candidate.health_status : nil,
      notes: notes(resource, current, target, delta)
    }
    result[:error] ||= "Escolha uma quantidade." if delta.zero?
    result
  end

  def self.friendly_error(target, maximum, candidate)
    return "Não há pontos suficientes para essa quantidade." if target.negative?
    return "Isso ultrapassa o máximo (#{maximum})." if target > maximum

    candidate.errors.full_messages.first
  end

  # Avisos de regra: só informam; nenhuma consequência é aplicada automaticamente por este modal.
  def self.notes(resource, current, target, delta)
    case resource
    when "determination_points"
      if delta.negative? && target <= 0 && current.positive?
        [ "Os Pontos de Determinação acabam e o personagem fica Suscetível. Uma perda adicional nessa condição pode reduzir o Nível de Determinação e avançar a Assimilação: isso é resolvido pelo Cabo de Guerra e pelo Teste de Assimilação, não por este controle." ]
      elsif delta.negative? && current.zero?
        [ "Sem Pontos de Determinação. Uma perda adicional é resolvida pelo Cabo de Guerra e pelo Teste de Assimilação." ]
      else
        []
      end
    when "assimilation_points"
      notes = []
      notes << "Gastar Pontos de Assimilação não aumenta o Nível de Assimilação e esgotá-los não causa mutação por si só." if delta.negative?
      notes << "Os Pontos de Assimilação são recuperados ao final de cada cena." if delta.negative? && target <= 0
      notes
    else
      target <= 0 && delta.negative? ? [ "Saúde zerada." ] : []
    end
  end
end
