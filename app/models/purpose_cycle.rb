class PurposeCycle < ApplicationRecord
  STATES = { "proposing" => "Recebendo propostas", "choosing" => "Recebendo adesões", "completed" => "Adesões concluídas" }.freeze
  belongs_to :campaign
  belongs_to :started_by, class_name: "User"
  has_many :participants, class_name: "PurposeCycleParticipant", dependent: :destroy
  enum :status, { proposing: 0, choosing: 1, completed: 2 }
  validates :number, numericality: { only_integer: true, greater_than: 1 }

  def refresh_phase!
    if participants.where(submitted_at: nil).exists?
      update!(status: :proposing)
    elsif participants.player.where(confirmed_at: nil).exists?
      update!(status: :choosing)
    else
      update!(status: :completed)
    end
  end
end
