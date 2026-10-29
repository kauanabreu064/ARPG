class CharacterSheetResourcesController < ApplicationController
  before_action :set_character_sheet

  def edit
  end

  def update
    attributes = params.expect(character_sheet: [ :health_points, :determination_points, :assimilation_points ])
    if UpdateCharacterSheetResources.call(sheet: @character_sheet, actor: Current.user, attributes: attributes)
      redirect_to campaign_character_sheet_path(@campaign), notice: "Recursos atualizados."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_character_sheet
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    membership = @campaign.campaign_memberships.find_by!(user: Current.user)
    @character_sheet = membership.character_sheet
    unless membership.player? && @character_sheet&.creation_completed? && @campaign.in_progress?
      redirect_to campaign_path(@campaign), alert: "Os recursos só podem ser atualizados na sua ficha concluída durante uma campanha em andamento."
    end
  end
end
