class CampaignInvitationsController < ApplicationController
  before_action :set_invitation, only: [ :show, :accept ]
  before_action :validate_invitation, only: [ :show, :accept ]

  def show
  end

  def accept
    if @invitation.campaign.campaign_memberships.exists?(user: Current.user)
      redirect_to campaign_path(@invitation.campaign),
        alert: "Você já participa desta mesa."
      return
    end

    CampaignInvitation.transaction do
      @invitation.campaign.campaign_memberships.create!(
        user: Current.user,
        role: :player
      )

      @invitation.update!(used_at: Time.current)
    end

    redirect_to campaign_path(@invitation.campaign),
      notice: "Você entrou na mesa com sucesso."
  end

  def create
    @campaign = Current.user.campaigns.find(params[:campaign_id])

    @membership = @campaign.campaign_memberships.find_by(user: Current.user)

    if !@membership.master?
      redirect_to campaign_path(@campaign),
                  alert: "Apenas o mestre pode gerar convites."
      return
    end

    @invitation = @campaign.campaign_invitations.create!

    token = @invitation.signed_id(
      purpose: :campaign_invitation
    )

    invitation_url = campaign_invitation_url(token)

    flash[:invitation_url] = invitation_url

    redirect_to campaign_path(@campaign)
  end

  private

  def set_invitation
    @invitation = CampaignInvitation.find_signed(
      params[:id],
      purpose: :campaign_invitation
    )
  end

  def validate_invitation
    if @invitation.nil?
      redirect_to campaigns_path, alert: "Convite inválido."
      return
    end
    if @invitation.used_at.present?
      redirect_to campaigns_path, alert: "Este convite já foi utilizado."
      nil
    end
  end
end
