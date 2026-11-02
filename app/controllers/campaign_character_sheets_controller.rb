class CampaignCharacterSheetsController < ApplicationController
  def show
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
    raise ActiveRecord::RecordNotFound unless viewer.master?

    @membership = @campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    @character_sheet = @membership.character_sheet
    raise ActiveRecord::RecordNotFound unless @character_sheet&.creation_completed?

    @collective_purposes = @membership.current_collective_purposes
    @read_only = true
    render "character_sheets/master_show"
  end
end
