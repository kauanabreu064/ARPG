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

  private

  def campaign_params
    params.expect(campaign: [ :name ])
  end
end
