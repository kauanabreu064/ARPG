class CharacterSheetResourcesController < ApplicationController
  before_action :set_character_sheet

  def edit
    redirect_to campaign_character_sheet_path(@campaign, anchor: "resources")
  end

  # Prévia sem gravar: usa o modelo da ficha para limites, condição física e avisos de regra.
  def preview
    result = ResourcePreview.call(sheet: @character_sheet, resource: params[:resource].to_s, delta: params[:delta])
    render json: result, status: result[:error] && !result.key?(:resource) ? :unprocessable_entity : :ok
  end

  def update
    attributes = params.expect(character_sheet: [ :health_points, :determination_points, :assimilation_points, :resource, :value, :delta, :expected_current ])
    if AdjustTugLevels::FIELDS.include?(attributes[:resource].to_s)
      success = AdjustTugLevels.call(sheet: @character_sheet, actor: Current.user, field: attributes[:resource].to_s,
        value: attributes[:value], expected_current: attributes[:expected_current])
      render json: { message: success ? "Limites atualizados." : @character_sheet.errors.full_messages.join(". ") }, status: success ? :ok : :unprocessable_entity
      return
    end
    if attributes[:resource] && params[:direction].present?
      attributes[:delta] = if %w[-1 1].include?(params[:direction]) && params[:amount].to_s.match?(/\A[1-9]\d{0,5}\z/)
        (params[:amount].to_i * params[:direction].to_i).to_s
      else
        "invalid"
      end
    end
    success = UpdateCharacterSheetResources.call(sheet: @character_sheet, actor: Current.user,
      attributes: attributes.except(:resource, :value, :delta, :expected_current), resource: attributes[:resource], delta: attributes[:delta], expected_current: attributes[:expected_current].presence)
    respond_to do |format|
      format.json { render json: { message: success ? "Recurso atualizado." : @character_sheet.errors.full_messages.join(". ") }, status: success ? :ok : :unprocessable_entity }
      format.html do
        if success
          redirect_to campaign_character_sheet_path(@campaign), notice: "Recursos atualizados."
        else
          render :edit, status: :unprocessable_entity
        end
      end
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
