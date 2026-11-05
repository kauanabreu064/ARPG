class CharacterSheetHistoryEntry < ApplicationRecord
  belongs_to :character_sheet
  belongs_to :actor, class_name: "User"

  belongs_to :restoration_request, class_name: "CharacterSheetRestorationRequest", optional: true
  belongs_to :experience_adjustment, optional: true
  belongs_to :shop_purchase, optional: true
  validates :before_snapshot, presence: true
  validates :resource_changes, presence: true, if: -> { event_type == "resource_update" }
  validates :event_type, inclusion: { in: %w[resource_update restoration experience_adjustment shop_purchase shop_refund inventory_update assimilation late_arrival aptitude_adjustment tug_adjustment] }

  def actor_label
    actor_name.presence || before_snapshot.dig("presentation", "actor_name") || actor.email_address
  end

  def change_lines
    if event_type == "tug_adjustment"
      labels = { "determination_level" => "Limite de Determinação", "assimilation_level" => "Limite de Assimilação",
        "determination_points" => "Determinação atual", "assimilation_points" => "Assimilação atual" }
      return labels.filter_map do |field, label|
        next unless field_changes.key?(field)

        before, after = field_changes.fetch(field)
        "#{label}: #{before || 'não informado'} → #{after || 'não informado'}"
      end
    end
    if event_type == "aptitude_adjustment"
      before, after = field_changes.fetch("effective_value")
      key = field_changes.fetch("adjusted_aptitude").first
      delta = after - before
      amount = delta.negative? ? "−#{delta.abs}" : "+#{delta}"
      return [ "#{amount} de #{Characteristic::ATTRIBUTE_LABELS.fetch(key)} (#{before} → #{after})", field_changes.fetch("adjustment_reason").last ]
    end
    if event_type == "late_arrival"
      before, after = field_changes.fetch("experience_points")
      items_before, items_after = field_changes.fetch("inventory_items")
      return [ "Entrada tardia: +#{after - before} XP; #{items_after.size - items_before.size} equipamento(s) adicional(is) definido(s) pelo mestre" ]
    end
    return [ field_changes.fetch("assimilation_event").last ] if event_type == "assimilation"

    if event_type == "inventory_update"
      before, after = field_changes.fetch("inventory_items")
      left = before.index_by { |item| item.fetch("id") }
      right = after.index_by { |item| item.fetch("id") }
      return (left.keys | right.keys).filter_map do |id|
        old = left[id]
        item = right[id]
        if old.nil?
          "Adicionado: #{item.fetch('quantity')} × #{item.fetch('name')}"
        elsif item.nil?
          "Removido: #{old.fetch('quantity')} × #{old.fetch('name')}"
        elsif old != item
          changes = %w[name quantity quality notes].filter_map do |key|
            next if old[key] == item[key]

            label = { "name" => "Arma", "quantity" => "Quantidade", "quality" => "Qualidade", "notes" => "Anotações" }.fetch(key)
            "#{label}: #{old[key]} → #{item[key]}"
          end
          "#{item.fetch('name')}: #{changes.join('; ')}"
        end
      end
    end
    if event_type == "restoration"
      return [ "Restauração aprovada — solicitação ##{restoration_request_id}" ]
    end
    if %w[shop_purchase shop_refund].include?(event_type)
      action = event_type == "shop_purchase" ? "Compra" : "Estorno"
      sign = event_type == "shop_purchase" ? "−" : "+"
      return [ "#{action}: #{shop_purchase.item_name} (#{sign}#{shop_purchase.cost} XP)" ]
    end
    if event_type == "experience_adjustment"
      before, after = field_changes.fetch("experience_points")
      delta = after - before
      amount = delta.negative? ? "−#{delta.abs}" : "+#{delta}"
      return [ "#{amount} de XP (#{before} → #{after})" ]
    end
    labels = { "health_points" => "Saúde", "determination_points" => "Determinação", "assimilation_points" => "Assimilação" }
    labels.filter_map do |attribute, label|
      next unless resource_changes.key?(attribute)

      before, after = resource_changes.fetch(attribute)
      if before.nil?
        "#{label}: não informado → #{after}"
      else
        delta = after - before
        amount = delta.negative? ? "−#{delta.abs}" : "+#{delta}"
        "#{amount} de #{label} (#{before} → #{after})"
      end
    end
  end
end
