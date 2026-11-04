class ManageAssimilation
  class Error < StandardError; end
  UUID = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

  def self.authorize!(sheet, actor, master: false)
    campaign = sheet.campaign_membership.campaign
    viewer = campaign.campaign_memberships.find_by!(user: actor)
    allowed = master ? viewer.master? : viewer.player? && viewer.id == sheet.campaign_membership_id
    raise ActiveRecord::RecordNotFound unless allowed
    raise Error, "A ficha deve estar concluída e a campanha em andamento." unless sheet.creation_completed? && campaign.reload.in_progress?
  end

  def self.start(sheet:, actor:, kind:, token:, singular_cards: [])
    sheet.with_lock do
      authorize!(sheet, actor, master: true)
      raise Error, "Identificador de operação inválido." unless token.to_s.match?(UUID)
      raise Error, "Tipo de Assimilação inválido." unless %w[initial advancement].include?(kind)
      allowed = Array(singular_cards).reject(&:blank?).uniq
      raise Error, "Carta Singular inválida." unless allowed.all? { |key| AssimilationCatalog::CARDS[key]&.fetch("category") == "I" }
      existing = sheet.assimilation_events.find_by(request_token: token)
      if existing
        raise Error, "Este formulário já foi usado para outro evento." unless existing.kind == kind && existing.allowed_singular_cards == allowed
        next existing
      end
      before = CharacterSheetSnapshot.capture(sheet)
      sheet.initial_assimilation_level ||= sheet.assimilation_level
      before_levels = sheet.attributes.slice(*AssimilationEvent::LEVEL_FIELDS)
      if kind == "advancement"
        raise Error, "O avanço exige Pontos de Determinação zerados e um nível de Determinação disponível." unless sheet.determination_points == 0 && sheet.determination_level.positive?
        sheet.determination_level -= 1
        sheet.assimilation_level += 1
        sheet.determination_points = sheet.determination_level
        sheet.assimilation_points = sheet.assimilation_points.to_i + 1
        level = sheet.assimilation_level
      else
        raise Error, "As Assimilações iniciais já foram registradas." if sheet.assimilation_events.initial.where.not(status: [ :cancelled, :reverted ]).exists?
        level = sheet.initial_assimilation_level
      end
      sheet.save!
      event = sheet.assimilation_events.create!(started_by: actor, request_token: token, kind: kind, level: level,
        before_levels: before_levels, after_levels: sheet.attributes.slice(*AssimilationEvent::LEVEL_FIELDS), allowed_singular_cards: allowed)
      history(sheet, actor, before, "Evento de Assimilação ##{event.id} iniciado")
      event
    end
  end

  def self.change(event:, actor:, operation:, revision:, attributes:)
    sheet = event.character_sheet
    sheet.with_lock do
      event.reload
      authorize!(sheet, actor, master: operation == "cancel")
      raise Error, "O evento mudou. Confira a tela atualizada." unless event.revision == revision
      raise Error, "Este evento já foi encerrado." if event.completed? || event.cancelled? || event.reverted?
      values = attributes.to_h.stringify_keys
      before = CharacterSheetSnapshot.capture(sheet)
      case operation
      when "roll"
        raise Error, "Os resultados não podem mudar após a primeira compra." if event.acquired_mutations.active.exists?
        totals = %w[A B C].to_h { |key| [ key, values[key].to_s.match?(/\A\d{1,2}\z/) ? values[key].to_i : nil ] }
        raise Error, "Os símbolos não correspondem a uma rolagem de 1d10 + #{event.level}d12." unless AssimilationCatalog.possible_totals?(event.level, totals)
        original = totals.dup
        modifiers = %w[A B C].to_h do |key|
          input = values.fetch("modifier_#{key}", "0").to_s
          value = input.match?(/\A-?\d{1,10}\z/) ? input.to_i : nil
          raise Error, "Modificador inválido." unless value && value.between?(-2_147_483_647, 2_147_483_647)
          [ key, value ]
        end
        justification = values.fetch("justification", "").to_s.strip
        raise Error, "Justifique os modificadores aplicados na mesa." if modifiers.values.any? { |value| !value.zero? } && justification.blank?
        raise Error, "A justificativa deve ter até 2000 caracteres." if justification.size > 2000
        totals = totals.to_h { |key, value| [ key, value + modifiers.fetch(key) ] }
        raise Error, "Os totais finais devem ser inteiros não negativos dentro do limite de armazenamento." unless totals.values.all? { |value| value.between?(0, 2_147_483_647) }
        clarity = ActiveModel::Type::Boolean.new.cast(values["clarity_of_purpose"]) || false
        totals["C"] = 0 if clarity
        sheet.assimilation_pressure += totals.fetch("C") - event.symbols.fetch("C", 0)
        event.update!(raw_symbols: original, roll_modifiers: modifiers, roll_justification: justification, symbols: totals, clarity_of_purpose: clarity, spent: { "A" => 0, "B" => 0, "C" => 0 }, cards: {}, status: :awaiting_cards)
      when "cards"
        raise Error, "Registre primeiro o resultado e não altere cartas após comprar." unless (event.awaiting_cards? || event.shopping?) && !event.acquired_mutations.active.exists?
        cards = %w[F G H I].to_h do |category|
          raise Error, "A lista de cartas é muito longa." if values[category].to_s.size > 300
          ranks = values[category].to_s.upcase.split(/[\s,;]+/).reject(&:blank?)
          [ category, ranks.map { |rank| "#{rank}#{category}" } ]
        end
        raise Error, "Informe somente cartas válidas." unless cards.values.flatten.all? { |key| AssimilationCatalog::CARDS.key?(key) }
        { "F" => "A", "G" => "B", "H" => "C" }.each do |category, symbol|
          raise Error, "A quantidade de cartas de #{AssimilationCatalog::CATEGORIES.fetch(category)} deve ser #{event.symbols.fetch(symbol)}." unless cards.fetch(category).size == event.symbols.fetch(symbol)
        end
        raise Error, "O mestre não disponibilizou essas cartas Singulares." unless (cards.fetch("I") - event.allowed_singular_cards).empty?
        event.update!(cards: cards, status: :shopping)
      when "complete"
        raise Error, "Gaste todos os símbolos antes de concluir." unless event.shopping? && event.remaining.values.all?(&:zero?)
        committed_pressure = event.acquired_mutations.active.select { |mutation| mutation.mutation_key.split(":").first.end_with?("H") }.sum { |mutation| mutation.cost.fetch("C") }
        sheet.assimilation_pressure += committed_pressure - event.symbols.fetch("C")
        event.update!(status: :completed)
      when "cancel"
        raise Error, "Não é possível cancelar depois de comprar mutações; utilize o histórico para restaurar a ficha." if event.acquired_mutations.active.exists?
        if event.advancement?
          levels = %w[determination_level assimilation_level]
          raise Error, "Os níveis mudaram depois do evento. O cancelamento não foi aplicado." unless levels.all? { |key| sheet.public_send(key) == event.after_levels.fetch(key) }
          levels.each { |key| sheet.public_send("#{key}=", event.before_levels.fetch(key)) }
          { "determination_points" => "determination_level", "assimilation_points" => "assimilation_level" }.each do |points, maximum|
            current = sheet.public_send(points)
            value = current == event.after_levels[points] ? event.before_levels[points] : current
            sheet.public_send("#{points}=", value.nil? ? nil : [ value, sheet.public_send(maximum) ].min)
          end
        end
        sheet.assimilation_pressure -= event.symbols.fetch("C", 0)
        event.update!(status: :cancelled)
      else
        raise Error, "Operação inválida."
      end
      sheet.save!
      history(sheet, actor, before, "Assimilação ##{event.id}: #{ { 'roll' => 'resultado físico registrado', 'cards' => 'cartas físicas registradas', 'complete' => 'concluída', 'cancel' => 'cancelada' }.fetch(operation) }")
      event
    end
  end

  def self.buy(event:, actor:, mutation_key:, token:)
    sheet = event.character_sheet
    sheet.with_lock do
      event.reload
      authorize!(sheet, actor)
      raise Error, "Identificador de operação inválido." unless token.to_s.match?(UUID)
      existing = sheet.acquired_mutations.find_by(request_token: token)
      if existing
        raise Error, "Este formulário já foi utilizado." unless existing.assimilation_event_id == event.id && existing.mutation_key == mutation_key
        next existing
      end
      raise Error, "Registre o resultado e as cartas antes de comprar." unless event.shopping?
      mutation = AssimilationCatalog::MUTATIONS[mutation_key]
      raise Error, "Mutação indisponível nas cartas informadas." unless mutation && event.cards.values.flatten.include?(mutation.fetch("card"))
      raise Error, "O evento não atingiu o nível de Assimilação exigido." if event.level < mutation.fetch("minimum_level")
      raise Error, "Esta mutação já foi adquirida." if sheet.acquired_mutations.active.exists?(mutation_key: mutation_key)
      raise Error, "Símbolos insuficientes." unless mutation.fetch("cost").all? { |key, cost| event.remaining.fetch(key) >= cost }
      before = CharacterSheetSnapshot.capture(sheet)
      purchase = sheet.acquired_mutations.create!(assimilation_event: event, request_token: token, mutation_key: mutation_key,
        name: mutation.fetch("name"), card_name: mutation.fetch("card_name"), description: mutation.fetch("description"),
        cost: mutation.fetch("cost"), bonuses: mutation.fetch("bonuses"))
      event.update!(spent: %w[A B C].to_h { |key| [ key, event.spent.fetch(key) + mutation.fetch("cost").fetch(key) ] })
      previous_potency = sheet.aptitude_value("potency")
      mutation.fetch("bonuses").each { |key, value| sheet.mutation_bonuses = sheet.mutation_bonuses.merge(key => sheet.mutation_bonus(key) + value) }
      sheet.adjust_health_for_potency(previous_potency)
      sheet.save!
      history(sheet, actor, before, "Mutação adquirida: #{purchase.name}")
      purchase
    end
  end

  def self.history(sheet, actor, before, label)
    sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, event_type: "assimilation",
      before_snapshot: before, resource_changes: {}, field_changes: { "assimilation_event" => [ nil, label ] })
  end
end
