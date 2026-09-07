class CampaignsController < ApplicationController
  def index
    @campaigns = Current.user.campaigns
  end

  def show
    @campaign = Current.user.campaigns.find(params[:id])
    @membership = @campaign.campaign_memberships.find_by(user: Current.user)
    if @membership.player?
      @character_sheet = @membership.character_sheet
    end
  end

  def new
    @campaign = Campaign.new
  end

  def create
    @campaign = Campaign.new(campaign_params)

    begin
      Campaign.transaction do
        @campaign.save!

        @campaign.campaign_memberships.create!(
          user: Current.user,
          role: :master
        )
      end

      redirect_to campaign_path(@campaign)

    rescue ActiveRecord::RecordInvalid
      render :new, status: :unprocessable_entity
    end
  end

  def start
    @campaign = Current.user.campaigns.find(params[:id])

    @membership = @campaign.campaign_memberships.find_by(
      user: Current.user
    )

    if !@membership.master?
      redirect_to campaign_path(@campaign), alert: "Apenas o mestre pode iniciar a campanha"
      return
    end

    if !@campaign.character_creation?
      redirect_to campaign_path(@campaign),
                  alert: "A campanha já foi iniciada."
      return
    end

    if !@campaign.all_players_ready?
        redirect_to campaign_path(@campaign), alert: "Nem todos os jogadores estão prontos"
      return
    end

    @campaign.in_progress!

    redirect_to campaign_path(@campaign),
                notice: "Campanha iniciada."
  end

  private

  def campaign_params
    params.expect(campaign: [ :name ])
  end
end
