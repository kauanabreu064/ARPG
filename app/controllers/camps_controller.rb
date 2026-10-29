class CampsController < ApplicationController
  before_action :set_context

  def show
    @camp = @campaign.camp || @campaign.build_camp
    @npcs = @camp.persisted? ? @camp.camp_npcs.order(:id).includes(:camp_npc_requests) : []
  end

  def history
    @camp = @campaign.camp
    @entries = @camp ? @camp.history_entries.order(id: :desc) : CampHistoryEntry.none
    @entries = @entries.where("id < ?", params[:before].to_i) if params[:before].present?
    @entries = @entries.limit(30)
  end

  def update
    values = params.expect(camp: [ *Camp::BASE_FIELDS.map(&:to_sym), :notes, *Camp::RESOURCE_LABELS.keys.map(&:to_sym) ])
    ManageCamp.call(campaign: @campaign, actor: Current.user, operation: params[:operation].to_s,
      revision: params[:revision].to_s, attributes: values)
    redirect_to campaign_camp_path(@campaign), notice: "Acampamento atualizado."
  rescue ManageCamp::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_camp_path(@campaign), alert: error.message
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end
end
