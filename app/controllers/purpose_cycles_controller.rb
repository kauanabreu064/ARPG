class PurposeCyclesController < ApplicationController
  before_action :set_campaign

  def index
    @cycles = @campaign.purpose_cycles.order(number: :desc)
    @purposes = @campaign.current_purpose_records
    @players = @campaign.campaign_memberships.where(role: :player).includes(character_sheet: :personal_purposes) if @viewer.master?
  end

  def show
    if Rails.env.development? && params[:id] == "preview"
      @preview_cycle = true
      @cycle = @campaign.purpose_cycles.build(number: (@campaign.purpose_cycles.maximum(:number) || 1) + 1,
        status: params[:stage] == "choosing" ? :choosing : :proposing)
      @cycle.id = 0
      proposals = [
        "Investigar os sinais de Assimilação e descobrir o que ameaça o refúgio.",
        "Recuperar uma oficina e construir ferramentas para a comunidade.",
        "Encontrar uma fonte de água limpa e proteger o caminho até ela.",
        "Resgatar as famílias isoladas nas ruínas antes da próxima tempestade.",
        "Criar uma rota segura de trocas com os outros refúgios."
      ]
      @participants = @campaign.campaign_memberships.includes(:user, :character_sheet).order(:id).map.with_index do |member, index|
        @cycle.participants.build(id: index + 1, campaign_membership: member, role: member.role,
          description: @cycle.choosing? ? proposals[index % proposals.size] : "",
          submitted_at: @cycle.choosing? ? Time.current : nil)
      end
      @participant = @participants.find { |member| member.campaign_membership_id == @viewer.id }
      return
    end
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
    attributes = params.fetch(:purpose_cycle, {}).permit(:description, :proposal_id)
    if %w[choose replace].include?(params[:operation].to_s) && attributes[:proposal_id].blank?
      return redirect_to campaign_purpose_cycle_path(@campaign, cycle), alert: "Escolha uma proposta antes de continuar."
    end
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
