class EquipmentProposalsController < ApplicationController
  before_action :set_campaign

  def index
    @proposals = visible_proposals.order(id: :desc)
    @proposals = @proposals.where("equipment_proposals.id < ?", params[:before].to_i) if params[:before].present?
    @proposals = @proposals.limit(50)
  end

  def new
    @sheet = player_sheet
    @revision = approved_revision
    @proposal = EquipmentProposal.new(@revision ? @revision.attributes.slice(*EquipmentProposal::DEFINITION_ATTRIBUTES) : { kind: :common, quality: 3 })
    @proposal.request_token = SecureRandom.uuid
  end

  def create
    @sheet = player_sheet
    @revision = approved_revision
    attributes = params.expect(equipment_proposal: [ :name, :kind, :description, :effects, :scarcity, :quality, :request_token ])
    proposal = EquipmentProposal.submit(sheet: @sheet, actor: Current.user, attributes: attributes, revision_of: @revision)
    redirect_to campaign_equipment_proposal_path(@campaign, proposal), notice: "Proposta enviada para análise do mestre."
  rescue EquipmentProposal::Error, ActiveRecord::RecordInvalid => error
    @proposal = error.is_a?(ActiveRecord::RecordInvalid) ? error.record : EquipmentProposal.new(attributes)
    flash.now[:alert] = error.message
    render :new, status: :unprocessable_entity
  end

  def show
    @proposal = visible_proposals.find(params[:id])
  end

  def review
    raise ActiveRecord::RecordNotFound unless @viewer.master?
    @proposal = visible_proposals.find(params[:id])
    result = @proposal.review_by(actor: Current.user, decision: params[:decision].to_s, comment: params[:review_comment].to_s)
    message = result == :already_reviewed ? "Esta proposta já foi analisada." : "Decisão registrada. Equipamentos aprovados ficam no catálogo e no inventário do solicitante."
    redirect_to campaign_equipment_proposal_path(@campaign, @proposal), notice: message
  rescue EquipmentProposal::Error, ManageCharacterInventory::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_equipment_proposal_path(@campaign, @proposal), alert: error.message
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end

  def player_sheet
    raise ActiveRecord::RecordNotFound unless @viewer.player? && @viewer.character_sheet&.creation_completed?
    @viewer.character_sheet
  end

  def approved_revision
    @campaign.equipment_proposals.approved.find(params[:revision_of_id]) if params[:revision_of_id].present?
  end

  def visible_proposals
    all = @campaign.equipment_proposals
    @viewer.master? ? all : all.where("equipment_proposals.requested_by_id = ? OR equipment_proposals.status = ?", Current.user.id, EquipmentProposal.statuses.fetch("approved"))
  end
end
