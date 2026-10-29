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
          sheet.assign_attributes(attributes)
          sheet.save!(context: :restoration)
          sheet.personal_purposes.destroy_all
          target.fetch("personal_purposes").each do |purpose|
            sheet.personal_purposes.create!(description: purpose.fetch("description"))
          end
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
