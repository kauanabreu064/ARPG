class CampNpcRequestsController < ApplicationController
  before_action :set_context

  def create
    change("request_create")
  end

  def update
    change("request_update")
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    raise ActiveRecord::RecordNotFound unless @campaign.campaign_memberships.find_by!(user: Current.user).master?
  end

  def change(operation)
    attributes = params.expect(camp_npc_request: [ :description, :status ])
    ManageCamp.call(campaign: @campaign, actor: Current.user, operation: operation,
      revision: params[:revision].to_s, attributes: attributes, npc_id: params[:npc_id], request_id: params[:id])
    redirect_to campaign_camp_path(@campaign, anchor: "npcs"), notice: "Requisição registrada."
  rescue ManageCamp::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_camp_path(@campaign, anchor: "npcs"), alert: error.message
  end
end
