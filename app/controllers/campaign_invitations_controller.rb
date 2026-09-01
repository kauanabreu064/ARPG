def show
  @invitation = CampaignInvitation.find_signed(
    params[:id],
    purpose: :campaign_invitation
  )

  if @invitation.nil?
    redirect_to campaigns_path, alert: "Convite inválido."
    return
  end

  if @invitation.used_at.present?
    redirect_to campaigns_path, alert: "Este convite já foi utilizado."
    return
  end
end