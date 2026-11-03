class ReviewCharacterSheetRestoration
  IMMUTABLE_ATTRIBUTES = %w[id campaign_membership_id created_at updated_at].freeze

  def self.call(request:, actor:, decision:, token:)
    request.with_lock do
      sheet = request.character_sheet
      membership = sheet.campaign_membership.campaign.campaign_memberships.find_by(user: actor)
      raise ActiveRecord::RecordNotFound unless membership&.master?
      next :already_reviewed unless request.pending?
      next :invalid_decision unless %w[approve reject].include?(decision)

      sheet.with_lock do
        next :campaign_unavailable unless sheet.campaign_membership.campaign.reload.in_progress?

        before = CharacterSheetSnapshot.capture(sheet)
        verified = CharacterSheetRestorationRequest.find_signed(token, purpose: "restoration_review:#{CharacterSheetSnapshot.fingerprint(before)}")
        next :stale_review unless verified&.id == request.id

        if decision == "approve"
          target = request.history_entry.before_snapshot
          attributes = target.fetch("attributes").slice(*CharacterSheet.column_names).except(*IMMUTABLE_ATTRIBUTES)
          attributes["campaign_aptitude_upgrades"] = target.fetch("attributes").fetch("campaign_aptitude_upgrades", {})
          attributes["campaign_characteristic_keys"] = target.fetch("attributes").fetch("campaign_characteristic_keys", [])
          attributes["inventory_items"] = target.fetch("attributes").fetch("inventory_items", nil)
          attributes["mutation_bonuses"] = target.fetch("attributes").fetch("mutation_bonuses", {})
          attributes["assimilation_pressure"] = target.fetch("attributes").fetch("assimilation_pressure", 0)
          attributes["initial_assimilation_level"] = target.fetch("attributes").fetch("initial_assimilation_level", nil)
          attributes["late_arrival_bonus_applied"] = target.fetch("attributes").fetch("late_arrival_bonus_applied", false)
          attributes["manual_aptitude_adjustments"] = target.fetch("attributes").fetch("manual_aptitude_adjustments", {})
          sheet.assign_attributes(attributes)
          sheet.save!(context: :restoration)
          sheet.personal_purposes.destroy_all
          target.fetch("personal_purposes").each do |purpose|
            sheet.personal_purposes.create!(description: purpose.fetch("description"))
          end
          saved_purchases = target.fetch("shop_purchases", []).index_by { |purchase| purchase.fetch("id") }
          purchases = sheet.shop_purchases.order(:id).lock.to_a
          unless (saved_purchases.keys - purchases.map(&:id)).empty?
            request.errors.add(:base, "Uma compra histórica não foi encontrada; a restauração não foi aplicada.")
            raise ActiveRecord::RecordInvalid.new(request)
          end
          purchases.each do |purchase|
            saved = saved_purchases[purchase.id]
            purchase.update!(status: saved ? saved.fetch("status") : :reverted,
              refunded_at: saved ? saved["refunded_at"] : purchase.refunded_at)
          end
          RestoreAssimilationState.call(sheet: sheet, snapshot: target)
          after = CharacterSheetSnapshot.capture(sheet.reload)
          resource_changes = UpdateCharacterSheetResources::ATTRIBUTES.filter_map do |key|
            values = [ before.fetch("attributes")[key], after.fetch("attributes")[key] ]
            [ key, values ] if values.first != values.last
          end.to_h
          sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, event_type: "restoration",
            restoration_request: request, before_snapshot: before, resource_changes: resource_changes,
            field_changes: CharacterSheetSnapshot.individual_changes(before, after))
        end
        request.update!(status: decision == "approve" ? :approved : :rejected,
          reviewed_by: actor, reviewed_at: Time.current, reviewed_snapshot: before)
        :reviewed
      end
    end
  end
end
