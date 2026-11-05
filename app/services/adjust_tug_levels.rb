class AdjustTugLevels
  FIELDS = %w[determination_level assimilation_level].freeze

  def self.call(sheet:, actor:, field:, value:, expected_current:)
    sheet.with_lock do
      membership = sheet.campaign_membership
      authorized = membership.user_id == actor.id || membership.campaign.campaign_memberships.find_by(user: actor)&.master?
      unless membership.player? && authorized && sheet.creation_completed? && membership.campaign.in_progress?
        sheet.errors.add(:base, "O Cabo de Guerra só pode ser ajustado durante a campanha.")
        next false
      end
      unless FIELDS.include?(field) && value.to_s.match?(/\A(?:10|[0-9])\z/)
        sheet.errors.add(:base, "Escolha um limite inteiro entre 0 e 10.")
        next false
      end
      unless expected_current.to_s == sheet.public_send(field).to_s
        sheet.errors.add(:base, "O limite mudou. Atualize a ficha antes de ajustar.")
        next false
      end

      snapshot = CharacterSheetSnapshot.capture(sheet)
      determination = field == "determination_level" ? value.to_i : 10 - value.to_i
      assimilation = 10 - determination
      sheet.determination_points = adjusted_points(sheet.determination_points, determination - sheet.determination_level, determination)
      sheet.assimilation_points = adjusted_points(sheet.assimilation_points, assimilation - sheet.assimilation_level, assimilation)
      sheet.determination_level = determination
      sheet.assimilation_level = assimilation
      next false unless sheet.save(context: :resource_update)

      changes = sheet.saved_changes.slice(*FIELDS, "determination_points", "assimilation_points")
      sheet.history_entries.create!(actor: actor, actor_name: actor.email_address,
        before_snapshot: snapshot, event_type: "tug_adjustment", resource_changes: {}, field_changes: changes) if changes.any?
      true
    end
  end

  def self.adjusted_points(current, delta, maximum)
    return nil if current.nil?

    (current + delta).clamp(0, maximum)
  end
  private_class_method :adjusted_points
end
