class CampsController < ApplicationController
  before_action :set_context

  def show
    @players = @campaign.campaign_memberships.where(role: :player).includes(:character_sheet).order(:id)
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
    camp = ManageCamp.call(campaign: @campaign, actor: Current.user, operation: params[:operation].to_s,
      revision: params[:revision].to_s, attributes: values)
    respond_to do |format|
      format.json { render json: { revision: camp.revision, total: camp.reserves_total, message: "Acampamento atualizado." } }
      format.html { redirect_to campaign_camp_path(@campaign), notice: "Acampamento atualizado." }
    end
  rescue ManageCamp::Error, ActiveRecord::RecordInvalid => error
    respond_to do |format|
      format.json { render json: { message: error.message }, status: :unprocessable_entity }
      format.html { redirect_to campaign_camp_path(@campaign), alert: error.message }
    end
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end
end
