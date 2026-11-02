class UpdateCharacterSheetResources
  ATTRIBUTES = %w[health_points determination_points assimilation_points].freeze

  def self.call(sheet:, actor:, attributes:, resource: nil, delta: nil, expected_current: nil)
    sheet.with_lock do
      membership = sheet.campaign_membership
      authorized = membership.user_id == actor.id || membership.campaign.campaign_memberships.find_by(user: actor)&.master?
      unless membership.player? && authorized && sheet.creation_completed? && membership.campaign.in_progress?
        sheet.errors.add(:base, "A atualização de recursos não está disponível.")
        next false
      end

      snapshot = CharacterSheetSnapshot.capture(sheet)
      if resource
        unless ATTRIBUTES.include?(resource) && delta.to_s.match?(/\A-?[1-9]\d{0,5}\z/)
          sheet.errors.add(:base, "Informe uma quantidade inteira válida.")
          next false
        end
        current = sheet.public_send(resource)
        if current.nil?
          sheet.errors.add(:base, "Defina o valor atual antes de ajustar este recurso.")
          next false
        end
        if expected_current && (!expected_current.to_s.match?(/\A\d+\z/) || expected_current.to_i != current)
          sheet.errors.add(:base, "Este recurso mudou. Atualize a ficha e tente novamente.")
          next false
        end
        value = current + delta.to_i
        value = [ value, 0 ].max if resource == "health_points"
        sheet.assign_attributes(resource => value)
      else
        sheet.assign_attributes(attributes.to_h.stringify_keys.slice(*ATTRIBUTES))
      end
      next false unless sheet.save(context: :resource_update)

      changes = sheet.saved_changes.slice(*ATTRIBUTES)
      if changes.any?
        sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, before_snapshot: snapshot, resource_changes: changes)
      end
      true
    end
  end
end
