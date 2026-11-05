class CampaignInvitationsController < ApplicationController
  before_action :set_invitation, only: [ :show, :accept ]
  before_action :validate_invitation, only: [ :show, :accept ]

  def show
  end

  def accept
    case @invitation.accept_by(Current.user)
    when :campaign_unavailable
      redirect_to campaigns_path, alert: "A campanha foi encerrada e não aceita novos participantes."
    when :already_used
      redirect_to campaigns_path, alert: "Este convite já foi utilizado."
    when :already_member
      redirect_to campaign_path(@invitation.campaign),
        alert: "Você já participa desta mesa."
    when :accepted
      redirect_to campaign_path(@invitation.campaign),
        notice: "Você entrou na mesa com sucesso."
    end
  end

  def create
    @campaign = Current.user.campaigns.find(params[:campaign_id])

    @membership = @campaign.campaign_memberships.find_by(user: Current.user)

    if !@membership.master?
      redirect_to campaign_path(@campaign),
                  alert: "Apenas o mestre pode gerar convites."
      return
    end

    @invitation = @campaign.with_lock do
      if @campaign.finished?
        redirect_to campaign_path(@campaign), alert: "A campanha foi encerrada e não aceita novos participantes."
        return
      end
      if @campaign.character_creation? && !@campaign.initial_equipment_rules_configured?
        redirect_to edit_campaign_initial_equipment_rules_path(@campaign), alert: "Defina os equipamentos extras antes de convidar jogadores."
        return
      end
      token = params[:request_token].presence
      if token && !token.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/i)
        raise ActionController::BadRequest
      end
      token ? @campaign.campaign_invitations.find_or_create_by!(creation_token: token) : @campaign.campaign_invitations.create!
    end

    token = @invitation.signed_id(
      purpose: :campaign_invitation
    )

    invitation_url = campaign_invitation_url(token)

    flash[:invitation_url] = invitation_url

    redirect_to campaign_path(@campaign)
  end

  private

  def set_invitation
    if Rails.env.development? && action_name == "show" && params[:id] == "preview"
      @preview_invitation = true
      @invitation = Current.user.campaigns.find(params[:campaign_id]).campaign_invitations.build
      return
    end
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
    if @invitation.campaign.finished?
      redirect_to campaigns_path, alert: "A campanha foi encerrada e não aceita novos participantes."
      return
    end
    if @invitation.used_at.present?
      redirect_to campaigns_path, alert: "Este convite já foi utilizado."
      nil
    end
  end
end
