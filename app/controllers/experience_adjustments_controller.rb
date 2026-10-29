class ExperienceAdjustmentsController < ApplicationController
  before_action :set_campaign
  before_action :require_ongoing_campaign, only: [ :new, :create ]

  def index
    @adjustments = ExperienceAdjustment.where(campaign: @campaign).order(id: :desc)
    @adjustments = @adjustments.where("id < ?", params[:before].to_i) if params[:before].present?
    @adjustments = @adjustments.limit(50)
  end

  def new
    @adjustment = ExperienceAdjustment.new(direction: "grant", request_token: SecureRandom.uuid, target_membership_ids: [])
    load_players
  end

  def create
    attributes = params.expect(experience_adjustment: [ :direction, :amount, :request_token, target_membership_ids: [] ])
    @adjustment = AdjustCampaignExperience.call(campaign: @campaign, actor: Current.user, attributes: attributes)
    if @adjustment.persisted?
      redirect_to campaign_experience_adjustment_path(@campaign, @adjustment), notice: "Operação de XP registrada."
    else
      load_players
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordInvalid => error
    @adjustment = ExperienceAdjustment.new(attributes)
    @adjustment.errors.add(:base, "A operação inteira foi cancelada: #{error.record.errors.full_messages.to_sentence}")
    load_players
    render :new, status: :unprocessable_entity
  end

  def show
    @adjustment = ExperienceAdjustment.where(campaign: @campaign).find(params[:id])
  end

  private

  def set_campaign
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    viewer = @campaign.campaign_memberships.find_by!(user: Current.user)
    raise ActiveRecord::RecordNotFound unless viewer.master?
  end

  def require_ongoing_campaign
    unless @campaign.in_progress?
      redirect_to campaign_path(@campaign), alert: "A experiência só pode ser alterada durante uma campanha em andamento."
    end
  end

  def load_players
    @players = @campaign.campaign_memberships.where(role: :player).joins(:character_sheet)
      .where(character_sheets: { creation_completed: true }).includes(:character_sheet, :user)
  end
end
