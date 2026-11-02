class LateArrivalSetupsController < ApplicationController
  before_action :set_context

  def edit
    @setup = @preview_late_arrival ? @member.build_late_arrival_setup(updated_by: Current.user) : (@member.late_arrival_setup || @member.build_late_arrival_setup(updated_by: Current.user))
    @catalog = InventoryCatalog.entries(campaign: @campaign)
  end

  def update
    attributes = params.expect(late_arrival_setup: [ :additional_xp, :catalog_key, :name, :description, :effects, :scarcity, :quantity, :quality, :notes, :item_id ])
    ConfigureLateArrival.call(member: @member, actor: Current.user, operation: params[:operation].to_s,
      revision: params[:revision].to_s, attributes: attributes)
    redirect_to campaign_edit_late_arrival_setup_path(@campaign, membership_id: @member.id), notice: params[:operation] == "confirm" ? "Ajustes confirmados. O jogador pode concluir a ficha." : "Configuração salva. Confirme os ajustes para liberar a conclusão."
  rescue ConfigureLateArrival::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_edit_late_arrival_setup_path(@campaign, membership_id: @member.id), alert: error.message
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    raise ActiveRecord::RecordNotFound unless @campaign.campaign_memberships.find_by!(user: Current.user).master?
    @preview_late_arrival = Rails.env.development? && action_name == "edit" && params[:preview] == "1"
    members = @campaign.campaign_memberships.where(role: :player)
    members = members.where(joined_after_start: true) unless @preview_late_arrival
    @member = members.find(params[:membership_id])
  end
end
