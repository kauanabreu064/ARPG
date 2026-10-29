class CharacterSheetHistoryEntry < ApplicationRecord
  belongs_to :character_sheet
  belongs_to :actor, class_name: "User"

  belongs_to :restoration_request, class_name: "CharacterSheetRestorationRequest", optional: true
  belongs_to :experience_adjustment, optional: true
  belongs_to :shop_purchase, optional: true
  validates :before_snapshot, presence: true
  validates :resource_changes, presence: true, if: -> { event_type == "resource_update" }
  validates :event_type, inclusion: { in: %w[resource_update restoration experience_adjustment shop_purchase shop_refund] }

  def actor_label
    actor_name.presence || before_snapshot.dig("presentation", "actor_name") || actor.email_address
  end

  def change_lines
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
