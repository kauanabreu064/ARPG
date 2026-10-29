class CharacteristicApprovalsController < ApplicationController
  def update
    campaign = Current.user.campaigns.find(params[:campaign_id])
    membership = campaign.campaign_memberships.find_by!(user: Current.user)
    unless membership.master? && campaign.character_creation?
      redirect_to campaign_path(campaign), alert: "Apenas o mestre pode aprovar durante a preparação."
      return
    end
    player = campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    sheet = player.character_sheet
    raise ActiveRecord::RecordNotFound unless sheet

    sheet.with_lock do
      if !sheet.creation_completed? && sheet.characteristic_keys.include?("estagio_avancado")
        sheet.update!(advanced_stage_approved: true)
      end
    end
    redirect_to campaign_path(campaign), notice: "Aprovação registrada. O mestre deve conduzir a rolagem e a escolha das Assimilações adicionais."
  end
end
