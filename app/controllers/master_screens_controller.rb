class MasterScreensController < ApplicationController
  def show
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    raise ActiveRecord::RecordNotFound unless @campaign.campaign_memberships.find_by!(user: Current.user).master?
  end
end
