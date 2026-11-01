class CharacterSheetRestorationRequestsController < ApplicationController
  before_action :set_campaign

  def index
    @requests = visible_requests.includes(:character_sheet, :history_entry).order(id: :desc)
    @requests = @requests.where("character_sheet_restoration_requests.id < ?", params[:before].to_i) if params[:before].present?
    @requests = @requests.limit(50)
  end

  def create
    unless @campaign.in_progress?
      redirect_to campaign_path(@campaign), alert: "Pedidos de restauração só podem ser feitos durante uma campanha em andamento."
      return
    end
    membership = @campaign.campaign_memberships.where(role: :player).find_by!(user: Current.user)
    sheet = membership.character_sheet
    raise ActiveRecord::RecordNotFound unless sheet

    entry = sheet.history_entries.find(params[:history_entry_id])
    request = CharacterSheetRestorationRequest.request_for(sheet: sheet, entry: entry, actor: Current.user)
    redirect_to campaign_character_sheet_restoration_request_path(@campaign, request), notice: "Pedido enviado para análise do mestre."
  end

  def show
    if Rails.env.development? && params[:id] == "preview"
      membership = @campaign.campaign_memberships.where(role: :player).find_by!(user: Current.user)
      sheet = membership.character_sheet
      raise ActiveRecord::RecordNotFound unless sheet
      entry = sheet.history_entries.find(params[:history_entry_id])
      @preview_restoration = true
      @request = CharacterSheetRestorationRequest.new(character_sheet: sheet, history_entry: entry, requested_by: Current.user,
        requested_snapshot: CharacterSheetSnapshot.capture(sheet), created_at: Time.current)
    else
      @request = visible_requests.find(params[:id])
    end
    sheet = @request.character_sheet
    @current_snapshot = @request.pending? ? sheet.with_lock { CharacterSheetSnapshot.capture(sheet) } : @request.reviewed_snapshot
    @later_changes = CharacterSheetSnapshot.individual_changes(@request.requested_snapshot, @current_snapshot)
    @restore_changes = CharacterSheetSnapshot.individual_changes(@current_snapshot, @request.history_entry.before_snapshot)
    @collective_changed = %w[collective_proposals collective_selection collective_purposes purpose_cycle_participations].any? do |key|
      @request.requested_snapshot.fetch(key, []) != @current_snapshot.fetch(key, [])
    end
    @review_token = @request.review_token(@current_snapshot) unless @preview_restoration
  end

  def review
    raise ActiveRecord::RecordNotFound unless @viewer.master?

    request = visible_requests.find(params[:id])
    result = ReviewCharacterSheetRestoration.call(request: request, actor: Current.user,
      decision: params[:decision].to_s, token: params[:review_token].to_s)
    message = case result
    when :reviewed then "Decisão registrada."
    when :stale_review then "A ficha mudou desde a análise. Confira as diferenças e confirme novamente."
    when :campaign_unavailable then "A restauração só pode ser decidida durante uma campanha em andamento."
    when :already_reviewed then "Este pedido já foi analisado."
    else "Escolha aprovar ou rejeitar o pedido."
    end
    redirect_to campaign_character_sheet_restoration_request_path(@campaign, request), notice: message
  rescue ActiveRecord::RecordInvalid => error
    redirect_to campaign_character_sheet_restoration_request_path(@campaign, request),
      alert: "A restauração não foi aplicada: #{error.record.errors.full_messages.to_sentence}"
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
  end

  def visible_requests
    requests = CharacterSheetRestorationRequest.joins(character_sheet: :campaign_membership)
      .where(campaign_memberships: { campaign_id: @campaign.id })
    @viewer.master? ? requests : requests.where(requested_by: Current.user)
  end
end
