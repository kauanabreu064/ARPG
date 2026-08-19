class MasterDashboardController < ApplicationController
  before_action :require_master

  def index
  end

  private

  def require_master
    unless Current.user.master?
      redirect_to player_dashboard_path, alert: "Acesso permitido apenas para mestres."
    end
  end
end
