class CharacterAptitudesController < ApplicationController
  def update
    campaign = Current.user.campaigns.find(params[:campaign_id])
    viewer = campaign.campaign_memberships.find_by!(user: Current.user)
    member = campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    raise ActiveRecord::RecordNotFound unless viewer.master? || viewer.id == member.id
    sheet = member.character_sheet || raise(ActiveRecord::RecordNotFound)
    AdjustCharacterAptitude.call(sheet: sheet, actor: Current.user,
      attributes: params.expect(aptitude: [ :attribute, :value, :expected_current, :reason ]))
    render json: { message: "Aptidão ajustada. Nenhum XP foi gasto; o motivo ficou no histórico." }
  rescue AdjustCharacterAptitude::Error, ActiveRecord::RecordInvalid => error
    message = error.is_a?(ActiveRecord::RecordInvalid) ? error.record.errors.full_messages.to_sentence : error.message
    render json: { message: message }, status: :unprocessable_entity
  end
end
