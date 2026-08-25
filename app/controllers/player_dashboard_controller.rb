class PlayerDashboardController < ApplicationController
  before_action :require_player

  def index
    @character_sheet = Current.user.character_sheet
  end

  private

  def require_player
    unless Current.user.player?
      redirect_to master_dashboard_path, alert: "Esta página é destinada aos jogadores."
    end
  end
end
