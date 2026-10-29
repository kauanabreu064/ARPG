class CampNpcRequest < ApplicationRecord
  STATUSES = { "open" => "Aberta", "completed" => "Concluída", "cancelled" => "Cancelada" }.freeze
  belongs_to :camp_npc
  enum :status, { open: 0, completed: 1, cancelled: 2 }, validate: true
  validates :description, presence: true, length: { maximum: 4000 }
end
