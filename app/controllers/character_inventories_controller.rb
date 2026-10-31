class CharacterInventoriesController < ApplicationController
  before_action :set_context

  def show
    @catalog_query = params[:q].to_s.first(200)
    @catalog_kind = params[:kind].to_s
    @catalog_items = InventoryCatalog.search(query: @catalog_query, kind: @catalog_kind, campaign: @campaign)
  end

  def update
    attributes = params.expect(inventory: [ :revision, :item_id, :catalog_key, :quantity, :quality, :notes, :weapon_key ])
    ManageCharacterInventory.call(sheet: @sheet, actor: Current.user, action: params[:operation], attributes: attributes)
    respond_to do |format|
      format.json { render json: { message: "Inventário atualizado." } }
      format.html { redirect_to campaign_character_inventory_path(@campaign, membership_id: @member.id), notice: "Inventário atualizado." }
    end
  rescue ManageCharacterInventory::Error, ActiveRecord::RecordInvalid => error
    respond_to do |format|
      format.json { render json: { message: error.message }, status: :unprocessable_entity }
      format.html { redirect_to campaign_character_inventory_path(@campaign, membership_id: @member.id), alert: error.message }
    end
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
    @member = @campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    raise ActiveRecord::RecordNotFound unless viewer.master? || viewer.id == @member.id

    @sheet = @member.character_sheet
    raise ActiveRecord::RecordNotFound unless @sheet&.creation_completed?
  end
end
