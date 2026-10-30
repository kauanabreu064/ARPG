class CollectivePurposeSelectionsController < ApplicationController
  before_action :set_context

  def edit
    @selection = @membership.collective_purpose_selection || @membership.build_collective_purpose_selection
  end

  def update
    attributes = params.expect(collective_purpose_selection: [ :collective_purpose_proposal_id ])
    if @membership.save_collective_selection(attributes[:collective_purpose_proposal_id], confirm: params[:confirm] == "true")
      redirect_to edit_campaign_collective_purpose_selection_path(@campaign), notice: "Adesão salva."
    else
      @selection = @membership.collective_purpose_selection
      @selection.reload if @selection.confirmed_at_in_database.present?
      render :edit, status: :unprocessable_entity
    end
  end

  def replace
    @selection = @membership.collective_purpose_selection
    raise ActiveRecord::RecordNotFound unless @selection

    attributes = params.expect(collective_purpose_selection: [ :replacement_proposal_id ])
    if @selection.replace_own_purpose(attributes[:replacement_proposal_id])
      redirect_to edit_campaign_collective_purpose_selection_path(@campaign), notice: "Propósito inerte substituído."
    else
      @selection.restore_attributes([ :replacement_proposal_id ])
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_context
    @campaign = Current.user.campaigns.find(params[:campaign_id])
    @membership = @campaign.campaign_memberships.find_by!(user: Current.user)
    unless @membership.player? && @membership.character_sheet&.creation_completed? &&
        @campaign.character_creation? && @campaign.collective_proposals_ready?
      redirect_to campaign_path(@campaign), alert: "Aguarde o envio de todas as propostas para aderir."
      return
    end
    @proposals = CollectivePurposeProposal.joins(:campaign_membership)
      .where(campaign_memberships: { campaign_id: @campaign.id })
      .where.not(campaign_membership_id: @membership.id)
      .includes(campaign_membership: :character_sheet).order(:id)
  end
end
