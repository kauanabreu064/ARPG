class CampNpc < ApplicationRecord
  FIELDS = %w[name health_current health_maximum satisfaction notes].freeze
  belongs_to :camp
  has_many :camp_npc_requests, dependent: :destroy
  validates :name, presence: true, length: { maximum: 200 }
  validates :satisfaction, :notes, length: { maximum: 2000 }
  validates :health_current, :health_maximum,
    numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2_147_483_647 }, allow_nil: true
  validate do
    if health_current && health_maximum && health_current > health_maximum
      errors.add(:health_current, "não pode ultrapassar a Saúde máxima.")
    end
  end

  def snapshot
    attributes.slice("id", *FIELDS).merge("requests" => camp_npc_requests.order(:id).map { |request| request.attributes.slice("id", "description", "status") })
  end
end
