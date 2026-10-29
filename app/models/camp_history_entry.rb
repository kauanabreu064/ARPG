class CampHistoryEntry < ApplicationRecord
  belongs_to :camp
  belongs_to :actor, class_name: "User"
  validates :actor_name, :event_label, :before_state, :after_state, presence: true
end
