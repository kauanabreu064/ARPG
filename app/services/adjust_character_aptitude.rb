class AdjustCharacterAptitude
  class Error < StandardError; end

  def self.call(sheet:, actor:, attributes:)
    sheet.with_lock do
      member = sheet.campaign_membership
      viewer = member.campaign.campaign_memberships.find_by(user: actor)
      raise ActiveRecord::RecordNotFound unless viewer && (viewer.master? || viewer.id == member.id)
      raise Error, "O ajuste exige uma ficha concluída e campanha em andamento." unless sheet.creation_completed? && member.campaign.reload.in_progress?
      values = attributes.to_h.stringify_keys
      key = values["attribute"].to_s
      raise Error, "Escolha um Instinto, Conhecimento ou Prática." unless ManualAptitudes::ATTRIBUTES.include?(key)
      raise Error, "Informe um valor inteiro válido." unless values["value"].to_s.match?(/\A\d{1,10}\z/)
      current = sheet.aptitude_value(key)
      raise Error, "Esta aptidão mudou. Confira o valor atualizado antes de ajustar." unless values["expected_current"].to_s == current.to_s
      target = values["value"].to_i
      unless target.between?(sheet.aptitude_minimum(key), sheet.aptitude_maximum(key))
        raise Error, "Informe um valor entre #{sheet.aptitude_minimum(key)} e #{sheet.aptitude_maximum(key)}."
      end
      reason = values["reason"].to_s.strip
      raise Error, "Informe o motivo do ajuste, com até 1000 caracteres." unless reason.present? && reason.size <= 1000
      next sheet if target == current

      before = CharacterSheetSnapshot.capture(sheet)
      previous_potency = sheet.aptitude_value("potency")
      adjustments = sheet.manual_aptitude_adjustments.merge(key => target - sheet.unadjusted_aptitude_value(key))
      adjustments.delete(key) if adjustments[key].zero?
      sheet.manual_aptitude_adjustments = adjustments
      sheet.adjust_health_for_potency(previous_potency)
      sheet.save!
      after = CharacterSheetSnapshot.capture(sheet.reload)
      sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, event_type: "aptitude_adjustment",
        before_snapshot: before, resource_changes: before["attributes"]["health_points"] == sheet.health_points ? {} : { "health_points" => [ before["attributes"]["health_points"], sheet.health_points ] },
        field_changes: CharacterSheetSnapshot.individual_changes(before, after).merge(
          "adjusted_aptitude" => [ key, key ], "effective_value" => [ current, target ], "adjustment_reason" => [ nil, reason ]))
      sheet
    end
  end
end
