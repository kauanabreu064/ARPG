class CharacterSheetRestorationRequest < ApplicationRecord
  belongs_to :character_sheet
  belongs_to :history_entry, class_name: "CharacterSheetHistoryEntry"
  belongs_to :requested_by, class_name: "User"
  belongs_to :reviewed_by, class_name: "User", optional: true

  enum :status, { pending: 0, approved: 1, rejected: 2 }
  validates :requested_snapshot, presence: true
  validate :entry_belongs_to_sheet

  def self.request_for(sheet:, entry:, actor:)
    sheet.with_lock do
      membership = sheet.campaign_membership
      unless membership.player? && membership.user_id == actor.id && entry.character_sheet_id == sheet.id && membership.campaign.in_progress?
        raise ActiveRecord::RecordNotFound
      end
      find_or_create_by!(character_sheet: sheet, history_entry: entry, requested_by: actor, status: :pending) do |request|
        request.requested_snapshot = CharacterSheetSnapshot.capture(sheet)
      end
    end
  end

  def review_token(snapshot)
    signed_id(purpose: "restoration_review:#{CharacterSheetSnapshot.fingerprint(snapshot)}")
  end

  private

  def entry_belongs_to_sheet
    if history_entry && history_entry.character_sheet_id != character_sheet_id
      errors.add(:history_entry, "não pertence a esta ficha.")
    end
  end
end
