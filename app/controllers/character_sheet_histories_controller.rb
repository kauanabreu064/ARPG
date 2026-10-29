class CharacterSheetHistoriesController < ApplicationController
  before_action :set_context

  def index
    entries = @current_sheet.history_entries.order(id: :desc)
    entries = entries.where("id < ?", params[:before].to_i) if params[:before].present?
    @entries = entries.limit(50)
  end

  def show
    @entry = @current_sheet.history_entries.find(params[:id])
    @character_sheet = CharacterSheetSnapshot.new(@entry.before_snapshot)
    @collective_purposes = @character_sheet.collective_purposes
    @historical = true
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
    @membership = @campaign.campaign_memberships.where(role: :player).find(params[:membership_id])
    raise ActiveRecord::RecordNotFound unless viewer.master? || viewer.id == @membership.id

    @current_sheet = @membership.character_sheet
    raise ActiveRecord::RecordNotFound unless @current_sheet
  end
end
