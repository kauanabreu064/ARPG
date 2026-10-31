class ShopCharacteristicRequestsController < ApplicationController
  before_action :set_campaign

  def index
    if @viewer.player?
      redirect_to campaign_character_sheet_path(@campaign, shop: "open", anchor: "experience-shop")
      return
    end
    @requests = visible_requests.order(id: :desc)
    @requests = @requests.where("id < ?", params[:before].to_i) if params[:before].present?
    @requests = @requests.limit(50)
  end

  def create
    member = @campaign.campaign_memberships.where(role: :player).find_by!(user: Current.user)
    sheet = member.character_sheet
    raise ActiveRecord::RecordNotFound unless sheet
    attributes = params.expect(characteristic_request: [ :item_key, :sense ])
    request = ShopCharacteristicRequest.request_for(sheet: sheet, actor: Current.user, item_key: attributes[:item_key], sense: attributes[:sense])
    redirect_to campaign_character_sheet_path(@campaign, shop: "open", anchor: "experience-shop"), notice: "Compra enviada ao mestre. Quando aprovada, a Característica será adicionada à ficha e o XP descontado."
  rescue ExperienceShop::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_character_sheet_path(@campaign, shop: "open", anchor: "experience-shop"), alert: error.message
  end

  def show
    @request = visible_requests.find(params[:id])
    redirect_to campaign_character_sheet_path(@campaign, shop: "open", anchor: "experience-shop") if @viewer.player?
  end

  def review
    raise ActiveRecord::RecordNotFound unless @viewer.master?
    @request = visible_requests.find(params[:id])
    @request.review_by(actor: Current.user, decision: params[:decision].to_s)
    redirect_to campaign_shop_characteristic_request_path(@campaign, @request), notice: @request.purchased? ? "Compra aprovada. A Característica foi adicionada à ficha e o XP descontado." : "Pedido não aprovado. Nenhum XP foi gasto."
  rescue ExperienceShop::Error, ActiveRecord::RecordInvalid => error
    redirect_to campaign_shop_characteristic_request_path(@campaign, @request), alert: error.message
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end

  def visible_requests
    requests = ShopCharacteristicRequest.joins(character_sheet: :campaign_membership)
      .where(campaign_memberships: { campaign_id: @campaign.id })
    @viewer.master? ? requests : requests.where(requested_by: Current.user)
  end
end
