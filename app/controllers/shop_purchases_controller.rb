class ShopPurchasesController < ApplicationController
  before_action :set_sheet

  def create
    attributes = params.expect(shop_purchase: [ :kind, :item_key, :request_token, :characteristic_request_id, :expected_level, :expected_cost ])
    ExperienceShop.buy(sheet: @sheet, actor: Current.user, attributes: attributes)
    redirect_to_shop(notice: "Investimento registrado. Confira o saldo e suas compras.")
  rescue ExperienceShop::Error, ActiveRecord::RecordInvalid => error
    redirect_to_shop(alert: error.message)
  end

  def refund
    ExperienceShop.refund(sheet: @sheet, actor: Current.user, purchase_id: params[:id])
    redirect_to_shop(notice: "Compra desfeita e XP devolvido.")
  rescue ExperienceShop::Error, ActiveRecord::RecordInvalid => error
    redirect_to_shop(alert: error.message)
  end

  private

  def set_sheet
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    member = @campaign.campaign_memberships.where(role: :player).find_by!(user: Current.user)
    @sheet = member.character_sheet
    raise ActiveRecord::RecordNotFound unless @sheet
  end

  def redirect_to_shop(**flash)
    redirect_to campaign_character_sheet_path(@campaign, shop: "open", anchor: "experience-shop"), **flash
  end
end
