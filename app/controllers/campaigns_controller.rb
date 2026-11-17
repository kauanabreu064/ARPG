class CampaignsController < ApplicationController
  def destroy
    campaign = Current.user.campaigns.find(params[:id])
    DestroyCampaign.call(campaign: campaign, actor: Current.user, confirmation: params[:confirmation_name])
    redirect_to campaigns_path, notice: "Mesa apagada. As contas dos participantes foram preservadas.", status: :see_other
  rescue DestroyCampaign::Error => error
    redirect_to campaign_path(campaign), alert: error.message, status: :see_other
  end

  def index
    memberships = Current.user.campaign_memberships
    @role_counts = { "all" => memberships.count, "master" => memberships.where(role: :master).count, "player" => memberships.where(role: :player).count }
    @sort = params[:sort] == "name" ? "name" : "recent"
    @role = %w[master player].include?(params[:role]) ? params[:role] : "all"
    @campaigns = Current.user.campaigns.includes(campaign_memberships: :user).order(@sort == "name" ? { name: :asc } : { updated_at: :desc })
    @campaigns = @campaigns.where(id: Current.user.campaign_memberships.where(role: @role).select(:campaign_id)) unless @role == "all"
    if params[:q].present?
      @campaigns = @campaigns.where("campaigns.name ILIKE ?", "%#{Campaign.sanitize_sql_like(params[:q])}%")
    end
    @campaigns = @campaigns.to_a
    @pending_by_campaign = pending_by_campaign(@campaigns)
  end

  def show
    @campaign = Current.user.campaigns.find(params[:id])
    @membership = @campaign.campaign_memberships.find_by(user: Current.user)
    @preview_collective_ready = Rails.env.development? && @membership.master? && @campaign.character_creation? && params[:preview_collective_ready] == "1"
    @preview_collective_started = Rails.env.development? && @membership.master? && @campaign.character_creation? && params[:preview_collective_started] == "1"
    if @membership.player?
      @character_sheet = @membership.character_sheet
    end
    if @membership.master?
      sheets = @campaign.character_sheets.select(:id)
      @pending_approvals = @campaign.finished? ? {} : {
        restoration: CharacterSheetRestorationRequest.pending.where(character_sheet_id: sheets).count,
        characteristic: ShopCharacteristicRequest.pending.where(character_sheet_id: sheets).count,
        equipment: EquipmentProposal.pending.where(character_sheet_id: sheets).count
      }
    end
    if @membership.master? && !@campaign.finished? && @campaign.initial_equipment_rules_configured?
      invitation = @campaign.campaign_invitations.where(used_at: nil).order(id: :desc).first
      @invitation_url = campaign_invitation_url(invitation.signed_id(purpose: :campaign_invitation)) if invitation
    end
  end

  def authorize_collective_preparation
    campaign = Current.user.campaigns.find(params[:id])
    raise ActiveRecord::RecordNotFound unless campaign.campaign_memberships.find_by!(user: Current.user).master?

    campaign.with_lock do
      unless campaign.character_creation? && campaign.individual_sheets_ready?
        redirect_to campaign_path(campaign), alert: "Aguarde todos concluírem suas fichas."
        return
      end
      campaign.update!(collective_preparation_authorized_at: Time.current) unless campaign.collective_preparation_authorized_at?
    end
    redirect_to campaign_path(campaign), notice: "Preparação coletiva autorizada."
  end

  def new
    @campaign = Campaign.new(creation_token: SecureRandom.uuid)
  end

  def create
    attributes = campaign_params
    token = attributes[:creation_token].presence || SecureRandom.uuid
    @campaign = Campaign.new(attributes.merge(creation_token: token))
    begin
      Current.user.with_lock do
        existing = Current.user.campaigns.find_by(creation_token: token)
        if existing
          @campaign = existing
        else
          @campaign.save!
          @campaign.campaign_memberships.create!(user: Current.user, role: :master)
        end
      end
      redirect_to(@campaign.initial_equipment_rules_configured? ? campaign_path(@campaign) : edit_campaign_initial_equipment_rules_path(@campaign))
    rescue ActiveRecord::RecordInvalid
      render :new, status: :unprocessable_entity
    rescue ActiveRecord::RecordNotUnique
      @campaign.creation_token = SecureRandom.uuid
      @campaign.errors.add(:base, "Este formulário já foi utilizado. Confira o nome e tente novamente.")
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

    @campaign.with_lock do
      if !@campaign.character_creation?
        redirect_to campaign_path(@campaign), alert: "A campanha já foi iniciada."
      elsif !@campaign.all_players_ready?
        redirect_to campaign_path(@campaign), alert: "Nem todos os jogadores estão prontos"
      else
        @campaign.in_progress!
        redirect_to campaign_path(@campaign), notice: "Campanha iniciada."
      end
    end
  end

  private

  def campaign_params
    params.expect(campaign: [ :name, :creation_token ])
  end

  private

  # Pendências do usuário por mesa, em consultas agrupadas: { id da mesa => { count:, label: } }
  def pending_by_campaign(campaigns)
    open_ids = campaigns.reject(&:finished?).map(&:id)
    return {} if open_ids.empty?
    roles = Current.user.campaign_memberships.where(campaign_id: open_ids).pluck(:campaign_id, :role).to_h
    master_ids = roles.select { |_id, role| role == "master" }.keys
    result = Hash.new { |hash, id| hash[id] = { count: 0, parts: [] } }
    add = lambda do |counts, singular, plural|
      counts.each do |id, count|
        next unless count.positive?
        result[id][:count] += count
        result[id][:parts] << "#{count} #{count == 1 ? singular : plural}"
      end
    end
    if master_ids.any?
      group = ->(scope) { scope.joins(character_sheet: :campaign_membership).where(campaign_memberships: { campaign_id: master_ids }).group("campaign_memberships.campaign_id").count }
      add.call(group.call(EquipmentProposal.pending), "proposta de equipamento", "propostas de equipamento")
      add.call(group.call(ShopCharacteristicRequest.pending), "pedido de Característica", "pedidos de Característica")
      add.call(group.call(CharacterSheetRestorationRequest.pending), "pedido de restauração", "pedidos de restauração")
    end
    player_ids = open_ids - master_ids
    if player_ids.any?
      sheets = CharacterSheet.joins(:campaign_membership).where(campaign_memberships: { campaign_id: player_ids, user_id: Current.user.id })
      with_sheet = sheets.pluck("campaign_memberships.campaign_id", :creation_completed)
      done = with_sheet.select { |_id, completed| completed }.map(&:first)
      add.call((player_ids - done).index_with { 1 }, "ficha a concluir", "fichas a concluir")
      waiting = AssimilationEvent.where(status: [ :awaiting_roll, :awaiting_cards, :shopping ], character_sheet_id: sheets.select(:id))
        .joins(character_sheet: :campaign_membership).group("campaign_memberships.campaign_id").count
      add.call(waiting, "Assimilação em andamento", "Assimilações em andamento")
    end
    result
  end
end
