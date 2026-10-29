class CampNpcsController < ApplicationController
  before_action :set_context

  def create
    change("npc_create")
  end

  def update
    change("npc_update")
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    raise ActiveRecord::RecordNotFound unless @campaign.campaign_memberships.find_by!(user: Current.user).master?
  end

  def change(operation)
    attributes = params.expect(camp_npc: CampNpc::FIELDS.map(&:to_sym))
    ManageCamp.call(campaign: @campaign, actor: Current.user, operation: operation,
      revision: params[:revision].to_s, attributes: attributes, npc_id: params[:id])
    redirect_to campaign_camp_path(@campaign, anchor: "npcs"), notice: "NPC registrado."
  rescue ManageCamp::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_camp_path(@campaign, anchor: "npcs"), alert: error.message
  end
end
