class CollectivePurposesController < ApplicationController
  before_action :set_membership

  def edit
    build_missing_proposals if @membership.can_edit_collective_purposes?
  end

  def update
    attributes = params.expect(campaign_membership: [
      collective_purpose_proposals_attributes: [ [ :id, :description, :_destroy ] ]
    ])

    if @membership.save_collective_draft(attributes, submit: params[:submit_proposal] == "true")
      redirect_to edit_campaign_collective_purposes_path(@campaign), notice: @membership.collective_proposals_submitted_at? ? "Proposta enviada." : "Rascunho salvo."
    else
      @membership.collective_proposals_submitted_at = @membership.collective_proposals_submitted_at_in_database
      build_missing_proposals
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_membership
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @membership = @campaign.campaign_memberships.find_by!(user: Current.user)
    unless @membership.collective_purposes_available?
      redirect_to campaign_path(@campaign), alert: "Conclua sua ficha para propor propósitos coletivos durante a preparação da campanha."
    end
  end

  def build_missing_proposals
    (1 - @membership.collective_purpose_proposals.size).times do
      @membership.collective_purpose_proposals.build
    end
  end
end
