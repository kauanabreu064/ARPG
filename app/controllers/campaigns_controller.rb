class CampaignsController < ApplicationController
  def index
    @campaigns = Current.user.campaigns
  end

  def show
    @campaign = Current.user.campaigns.find(params[:id])
    @membership = @campaign.campaign_memberships.find_by(user: Current.user)
    if @membership.player?
      @character_sheet = @membership.character_sheet
    end
  end
end
