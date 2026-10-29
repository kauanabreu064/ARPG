class PurposeActivityEntry < ApplicationRecord
  belongs_to :campaign
  belongs_to :actor, class_name: "User"
  validates :event_label, :actor_name, presence: true
end
