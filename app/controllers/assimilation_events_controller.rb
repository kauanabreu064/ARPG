class AssimilationEventsController < ApplicationController
  before_action :set_campaign

  def index
    @events = visible_events.includes(:character_sheet).order(id: :desc)
    @events = @events.where("assimilation_events.id < ?", params[:before].to_i) if params[:before].present?
    @events = @events.limit(30)
    @players = @campaign.campaign_memberships.where(role: :player).includes(character_sheet: :assimilation_events) if @viewer.master?
  end

  def create
    raise ActiveRecord::RecordNotFound unless @viewer.master?
    sheet = @campaign.campaign_memberships.where(role: :player).find(params[:membership_id]).character_sheet
    raise ActiveRecord::RecordNotFound unless sheet
    event = ManageAssimilation.start(sheet: sheet, actor: Current.user, kind: params[:kind].to_s,
      token: params[:request_token].to_s, singular_cards: params[:singular_cards])
    redirect_to campaign_assimilation_event_path(@campaign, event), notice: "Evento de Assimilação iniciado."
  rescue ManageAssimilation::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_assimilation_events_path(@campaign), alert: error.message
  end

  def show
    @event = visible_events.find(params[:id])
    @sheet = @event.character_sheet
    @owned_keys = @sheet.acquired_mutations.active.pluck(:mutation_key)
    if Rails.env.development? && %w[1 2 3 4].include?(params[:preview_step])
      @preview_step = params[:preview_step].to_i
      @event = @event.dup.tap do |preview|
        preview.id = params[:id]
        preview.status = %w[awaiting_roll awaiting_cards shopping completed].fetch(@preview_step - 1)
        preview.raw_symbols = { "A" => 2, "B" => 1, "C" => 1 }
        preview.symbols = preview.raw_symbols
        preview.spent = @preview_step == 4 ? preview.symbols : { "A" => 0, "B" => 0, "C" => 0 }
        preview.cards = @preview_step >= 3 ? { "F" => [ "AF" ], "G" => [ "AG" ], "H" => [ "AH" ], "I" => [] } : {}
      end
      @owned_keys = []
    end
  end

  def update
    event = visible_events.find(params[:id])
    attributes = params.expect(assimilation: [ :A, :B, :C, :clarity_of_purpose, :modifier_A, :modifier_B, :modifier_C, :justification, :F, :G, :H, :I ])
    ManageAssimilation.change(event: event, actor: Current.user, operation: params[:operation].to_s,
      revision: params[:revision].to_s, attributes: attributes)
    redirect_to campaign_assimilation_event_path(@campaign, event), notice: "Evento atualizado."
  rescue ManageAssimilation::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_assimilation_event_path(@campaign, event), alert: error.message
  end

  def buy
    event = visible_events.find(params[:id])
    ManageAssimilation.buy(event: event, actor: Current.user, mutation_key: params[:mutation_key].to_s, token: params[:request_token].to_s)
    redirect_to campaign_assimilation_event_path(@campaign, event), notice: "Mutação registrada na ficha."
  rescue ManageAssimilation::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_assimilation_event_path(@campaign, event), alert: error.message
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end

  def visible_events
    events = AssimilationEvent.joins(character_sheet: :campaign_membership).where(campaign_memberships: { campaign_id: @campaign.id })
    @viewer.master? ? events : events.where(campaign_memberships: { id: @viewer.id })
  end
end
