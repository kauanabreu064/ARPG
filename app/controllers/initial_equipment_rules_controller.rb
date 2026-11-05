class InitialEquipmentRulesController < ApplicationController
  before_action :set_campaign

  def edit
  end

  def update
    attributes = params.expect(campaign: [ :initial_equipment_extras_allowed, :initial_equipment_scarcity_limit ])
    first_confirmation = !@campaign.initial_equipment_rules_configured?
    if @campaign.update(attributes.merge(initial_equipment_rules_confirmed_at: @campaign.initial_equipment_rules_confirmed_at || Time.current))
      redirect_to campaign_path(@campaign), notice: first_confirmation ? "Equipamentos extras definidos. Agora você pode convidar os jogadores." : "Regras de equipamentos iniciais salvas."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    membership = @campaign.campaign_memberships.find_by!(user: Current.user)
    unless membership.master? && @campaign.character_creation?
      redirect_to campaign_path(@campaign), alert: "Apenas o mestre pode configurar equipamentos durante a preparação."
    end
  end
end
