class CampaignCharacterSheetResourcesController < ApplicationController
  def update
    campaign = Current.user.campaigns.find(params[:campaign_id])
    raise ActiveRecord::RecordNotFound unless campaign.campaign_memberships.find_by!(user: Current.user).master?
    member = campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    sheet = member.character_sheet
    raise ActiveRecord::RecordNotFound unless sheet&.creation_completed?
    values = params.expect(character_sheet: [ :resource, :value, :expected_current ])
    field = values[:resource].to_s
    unless (UpdateCharacterSheetResources::ATTRIBUTES + AdjustTugLevels::FIELDS).include?(field) && values[:value].to_s.match?(/\A\d{1,10}\z/)
      render json: { message: "Informe um recurso e uma quantidade inteira válidos." }, status: :unprocessable_entity
      return
    end
    success = sheet.with_lock do
      expected = sheet[field]&.to_s || "unknown"
      if values[:expected_current] != expected
        sheet.errors.add(:base, "Este recurso mudou. Atualize a mesa para conferir o valor atual antes de ajustar.")
        false
      else
        if AdjustTugLevels::FIELDS.include?(field)
          AdjustTugLevels.call(sheet: sheet, actor: Current.user, field: field, value: values[:value], expected_current: values[:expected_current])
        else
          UpdateCharacterSheetResources.call(sheet: sheet, actor: Current.user, attributes: { field => values[:value] })
        end
      end
    end
    if success
      render json: { message: "Recurso atualizado.", resources: {
        health_points: sheet.health_points, determination_points: sheet.determination_points, assimilation_points: sheet.assimilation_points,
        maximum_health: sheet.maximum_health, determination_level: sheet.determination_level, assimilation_level: sheet.assimilation_level,
        health_status: sheet.health_points.nil? ? "Não informada" : sheet.health_status
      } }
    else
      render json: { message: sheet.errors.full_messages.join(". ") }, status: :unprocessable_entity
    end
  end
end
