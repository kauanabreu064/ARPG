class UpdateCharacterSheetResources
  ATTRIBUTES = %w[health_points determination_points assimilation_points].freeze

  def self.call(sheet:, actor:, attributes:)
    sheet.with_lock do
      membership = sheet.campaign_membership
      unless membership.player? && membership.user_id == actor.id && sheet.creation_completed? && membership.campaign.in_progress?
        sheet.errors.add(:base, "A atualização de recursos não está disponível.")
        next false
      end

      snapshot = CharacterSheetSnapshot.capture(sheet)
      sheet.assign_attributes(attributes.to_h.stringify_keys.slice(*ATTRIBUTES))
      next false unless sheet.save(context: :resource_update)

      changes = sheet.saved_changes.slice(*ATTRIBUTES)
      if changes.any?
        sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, before_snapshot: snapshot, resource_changes: changes)
      end
      true
    end
  end
end
