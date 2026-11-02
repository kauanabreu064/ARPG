class CampaignUpdatesController < ApplicationController
  def self.directory_version(user)
    Digest::SHA256.hexdigest(user.campaigns.order(:id).pluck(:id, :sync_version).to_json)
  end

  def index
    response.headers["Cache-Control"] = "no-store"
    render json: { version: self.class.directory_version(Current.user) }
  end

  def show
    campaign = Current.user.campaigns.find(params[:campaign_id])
    response.headers["Cache-Control"] = "no-store"
    render json: { version: campaign.sync_version.to_s }
  end
end
