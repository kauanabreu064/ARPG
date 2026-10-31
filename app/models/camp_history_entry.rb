class CampHistoryEntry < ApplicationRecord
  belongs_to :camp
  belongs_to :actor, class_name: "User"
  validates :actor_name, :event_label, :before_state, :after_state, presence: true
  def change_lines
    lines = []
    { "resources" => Camp::RESOURCE_LABELS, "base" => Camp::FIELD_LABELS }.each do |section, labels|
      labels.each do |key, label|
        before = before_state.dig(section, key)
        after = after_state.dig(section, key)
        next if before == after
        if before.is_a?(Numeric) && after.is_a?(Numeric)
          delta = after - before
          lines << { text: "#{delta.positive? ? '+' : '−'}#{delta.abs} #{label} · #{before} → #{after}", direction: delta.positive? ? "increase" : "decrease" }
        else
          lines << { text: "#{label}: #{before.nil? ? 'Não informado' : before} → #{after.nil? ? 'Não informado' : after}", direction: "neutral" }
        end
      end
    end
    lines << { text: "Anotações atualizadas", direction: "neutral" } if before_state["notes"] != after_state["notes"]
    lines << { text: event_label, direction: "neutral" } if before_state["npcs"] != after_state["npcs"]
    lines.presence || [ { text: event_label, direction: "neutral" } ]
  end
end
