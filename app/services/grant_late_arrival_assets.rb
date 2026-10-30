class GrantLateArrivalAssets
  def self.call(sheet)
    return if sheet.late_arrival_bonus_applied?
    setup = LateArrivalSetup.find_by!(campaign_membership_id: sheet.campaign_membership_id)
    unless setup.confirmed?
      sheet.errors.add(:base, "Aguarde a confirmação dos ajustes de entrada pelo mestre.")
      raise ActiveRecord::RecordInvalid.new(sheet)
    end
    before = CharacterSheetSnapshot.capture(sheet)
    sheet.inventory_items = sheet.current_inventory + setup.items.deep_dup
    sheet.experience_points += setup.additional_xp
    sheet.late_arrival_bonus_applied = true
    sheet.save!
    sheet.history_entries.create!(actor: setup.confirmed_by, actor_name: setup.confirmed_by.email_address,
      event_type: "late_arrival", before_snapshot: before, resource_changes: {},
      field_changes: { "experience_points" => [ before.fetch("attributes").fetch("experience_points"), sheet.experience_points ],
        "inventory_items" => [ before.fetch("presentation").fetch("inventory"), sheet.current_inventory ],
        "late_arrival_bonus_applied" => [ false, true ] })
  end
end
