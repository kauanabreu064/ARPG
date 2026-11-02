class HomeController < ApplicationController
  def index
    redirect_to campaigns_path
  end
end
