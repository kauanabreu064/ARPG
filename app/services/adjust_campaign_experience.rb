class AdjustCampaignExperience
  def self.call(campaign:, actor:, attributes:)
    values = attributes.to_h.stringify_keys.slice("direction", "amount", "request_token", "target_membership_ids")
    raw_ids = values["target_membership_ids"]
    adjustment = ExperienceAdjustment.new(values.except("target_membership_ids").merge(campaign: campaign, actor: actor))
    unless raw_ids.is_a?(Array) && raw_ids.reject(&:blank?).all? { |id| id.to_s.match?(/\A[1-9]\d*\z/) }
      adjustment.errors.add(:base, "Selecione jogadores válidos.")
      return adjustment
    end
    ids = raw_ids.reject(&:blank?).map(&:to_i).uniq.sort
    adjustment.target_membership_ids = ids
    return adjustment unless adjustment.valid?

    campaign.with_lock do
      viewer = campaign.campaign_memberships.find_by(user: actor)
      raise ActiveRecord::RecordNotFound unless viewer&.master?
      unless campaign.in_progress?
        adjustment.errors.add(:base, "A experiência só pode ser alterada durante uma campanha em andamento.")
        next adjustment
      end
      existing = ExperienceAdjustment.find_by(campaign: campaign, request_token: adjustment.request_token)
      if existing
        if existing.actor_id == actor.id && existing.direction == adjustment.direction &&
            existing.amount == adjustment.amount && existing.target_membership_ids == ids
          next existing
        end
        adjustment.errors.add(:base, "Esta operação já foi utilizada. Abra uma nova operação de XP.")
        next adjustment
      end

      members = campaign.campaign_memberships.where(id: ids, role: :player).pluck(:id)
      sheets = CharacterSheet.where(campaign_membership_id: members).order(:id).lock.to_a
      unless members.size == ids.size && sheets.size == ids.size && sheets.all?(&:creation_completed?)
        adjustment.errors.add(:base, "Selecione apenas jogadores desta campanha com ficha concluída.")
        next adjustment
      end
      sheets.each do |sheet|
        balance = sheet.experience_points + adjustment.signed_amount
        if balance.negative?
          adjustment.errors.add(:base, "#{sheet.name}: saldo insuficiente. Desfaça investimentos antes de retirar esse XP; compras não são desfeitas automaticamente.")
        elsif balance > 2_147_483_647
          adjustment.errors.add(:base, "#{sheet.name}: o saldo excederia a capacidade de armazenamento.")
        end
      end
      next adjustment if adjustment.errors.any?

      adjustment.save!
      sheets.each do |sheet|
        snapshot = CharacterSheetSnapshot.capture(sheet)
        before = sheet.experience_points
        sheet.update!(experience_points: before + adjustment.signed_amount)
        sheet.history_entries.create!(actor: actor, actor_name: actor.email_address,
          event_type: "experience_adjustment", experience_adjustment: adjustment,
          before_snapshot: snapshot, resource_changes: {},
          field_changes: { "experience_points" => [ before, sheet.experience_points ] })
      end
      adjustment
    end
  end
end
