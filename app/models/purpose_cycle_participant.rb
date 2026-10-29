class PurposeCycleParticipant < ApplicationRecord
  belongs_to :purpose_cycle
  belongs_to :campaign_membership
  belongs_to :selected_participant, class_name: "PurposeCycleParticipant", optional: true
  belongs_to :replacement_participant, class_name: "PurposeCycleParticipant", optional: true
  belongs_to :fulfilled_by, class_name: "User", optional: true
  belongs_to :renewed_in_cycle, class_name: "PurposeCycle", optional: true
  enum :role, { master: 0, player: 1 }
  validates :description, length: { maximum: 4000 }, presence: true, if: -> { submitted_at.present? }

  def reference
    "cycle:#{id}"
  end

  def fulfilled?
    fulfilled_at.present?
  end

  def active?
    return false if fulfilled?
    supporters = purpose_cycle.participants.player.where.not(confirmed_at: nil)
      .where("selected_participant_id = :id OR replacement_participant_id = :id", id: id).distinct.count(:campaign_membership_id)
    supporters += 1 if player? && replacement_participant_id.nil?
    supporters >= 2
  end

  def current_purposes
    return [] unless player? && confirmed_at.present?
    [ replacement_participant || self, selected_participant ].compact
  end

  def can_replace_own_purpose?
    player? && confirmed_at.present? && purpose_cycle.completed? && replacement_participant_id.nil? &&
      !fulfilled? && !active? && !purpose_cycle.campaign.purpose_cycles.where("number > ?", purpose_cycle.number).exists?
  end
end
