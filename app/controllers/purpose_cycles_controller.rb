class PurposeCyclesController < ApplicationController
  before_action :set_campaign

  def index
    @cycles = @campaign.purpose_cycles.order(number: :desc)
    @purposes = @campaign.current_purpose_records
    @players = @campaign.campaign_memberships.where(role: :player).includes(character_sheet: :personal_purposes) if @viewer.master?
  end

  def show
    @cycle = @campaign.purpose_cycles.find(params[:id])
    @participants = @cycle.participants.includes(campaign_membership: :user).order(:id)
    @participant = @participants.find { |member| member.campaign_membership_id == @viewer.id }
  end

  def history
    @entries = @campaign.purpose_activity_entries.order(id: :desc)
    @entries = @entries.where("id < ?", params[:before].to_i) if params[:before].present?
    @entries = @entries.limit(50)
  end

  def fulfill
    ManagePurposeCycles.fulfill(campaign: @campaign, actor: Current.user, reference: params[:reference].to_s)
    redirect_to campaign_purpose_cycles_path(@campaign), notice: "Cumprimento registrado. O mestre pode abrir o próximo ciclo."
  rescue ManagePurposeCycles::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_purpose_cycles_path(@campaign), alert: error.message
  end

  def create
    cycle = ManagePurposeCycles.start(campaign: @campaign, actor: Current.user, token: params[:request_token].to_s)
    redirect_to campaign_purpose_cycle_path(@campaign, cycle), notice: "Novo ciclo aberto. Propósitos anteriores não cumpridos permanecem."
  rescue ManagePurposeCycles::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_purpose_cycles_path(@campaign), alert: error.message
  end

  def update
    cycle = @campaign.purpose_cycles.find(params[:id])
    attributes = params.expect(purpose_cycle: [ :description, :proposal_id ])
    ManagePurposeCycles.change(cycle: cycle, actor: Current.user, operation: params[:operation].to_s, attributes: attributes)
    redirect_to campaign_purpose_cycle_path(@campaign, cycle), notice: "Etapa registrada."
  rescue ManagePurposeCycles::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_purpose_cycle_path(@campaign, cycle), alert: error.message
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end
end
