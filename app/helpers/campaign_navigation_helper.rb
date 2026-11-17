# Navegação interna da mesa (abas do cabeçalho) e a linha de "o que fazer agora".
module CampaignNavigationHelper
  SECTION_BY_CONTROLLER = {
    "campaigns" => :mesa,
    "character_sheets" => :ficha, "campaign_character_sheets" => :ficha,
    "character_sheet_histories" => :ficha, "character_sheet_restoration_requests" => :ficha,
    "late_arrival_setups" => :mesa, "initial_equipment_rules" => :mesa,
    "camps" => :camp,
    "purpose_cycles" => :purposes, "collective_purposes" => :purposes, "collective_purpose_selections" => :purposes,
    "assimilation_events" => :assimilation,
    "equipment_proposals" => :equipment, "character_inventories" => :equipment, "shop_characteristic_requests" => :equipment,
    "experience_adjustments" => :xp,
    "master_screens" => :screen
  }.freeze

  def campaign_nav_membership
    return unless @campaign&.persisted? && Current.user
    @campaign_nav_membership ||= @campaign.campaign_memberships.find_by(user_id: Current.user.id)
  end

  def campaign_nav_section
    SECTION_BY_CONTROLLER[controller_name]
  end

  # [[chave, rótulo, caminho], ...] respeitando o papel e a fase da campanha
  def campaign_nav_items
    membership = campaign_nav_membership
    return [] unless membership
    items = [ [ :mesa, "Mesa", campaign_path(@campaign) ] ]
    sheet = membership.character_sheet
    items << [ :ficha, "Ficha", campaign_character_sheet_path(@campaign) ] if membership.player? && sheet&.creation_completed?
    # Jogadores chegam às demais áreas pela ficha; a mesa deles só expõe a ficha e os participantes.
    if membership.master? && (@campaign.in_progress? || @campaign.finished?)
      items << [ :camp, "Acampamento", campaign_camp_path(@campaign) ]
      items << [ :purposes, "Propósitos", campaign_purpose_cycles_path(@campaign) ]
      items << [ :assimilation, "Assimilação", campaign_assimilation_events_path(@campaign) ]
      items << [ :equipment, "Equipamentos", campaign_equipment_proposals_path(@campaign) ]
      items << [ :xp, "XP", campaign_experience_adjustments_path(@campaign) ]
    end
    items << [ :screen, "Escudo", campaign_master_screen_path(@campaign) ] if membership.master?
    items
  end

  # Próxima ação do usuário nesta mesa: [texto, rótulo do link, caminho] ou nil.
  def campaign_next_action
    membership = campaign_nav_membership
    return unless membership && @campaign.persisted?
    return if @campaign.finished?
    membership.master? ? master_next_action : player_next_action(membership)
  end

  private

  def master_next_action
    sheet_ids = @campaign.character_sheets.select(:id)
    equipment = EquipmentProposal.pending.where(character_sheet_id: sheet_ids).count
    return [ pluralize_pt(equipment, "proposta de equipamento aguarda", "propostas de equipamento aguardam") + " sua análise.", "Analisar", campaign_equipment_proposals_path(@campaign) ] if equipment.positive?
    characteristic = ShopCharacteristicRequest.pending.where(character_sheet_id: sheet_ids).count
    return [ pluralize_pt(characteristic, "pedido de Característica aguarda", "pedidos de Característica aguardam") + " sua decisão.", "Ver pedidos", campaign_shop_characteristic_requests_path(@campaign) ] if characteristic.positive?
    restoration = CharacterSheetRestorationRequest.pending.where(character_sheet_id: sheet_ids).count
    return [ pluralize_pt(restoration, "pedido de restauração aguarda", "pedidos de restauração aguardam") + " sua decisão.", "Ver pedidos", campaign_character_sheet_restoration_requests_path(@campaign) ] if restoration.positive?
    event = AssimilationEvent.where(character_sheet_id: sheet_ids, status: [ :awaiting_roll, :awaiting_cards, :shopping ]).order(:id).first if @campaign.in_progress?
    return [ "Há uma Assimilação em andamento para #{event.character_sheet.name}.", "Acompanhar", campaign_assimilation_event_path(@campaign, event) ] if event
    nil
  end

  def player_next_action(membership)
    sheet = membership.character_sheet
    return [ "Dê vida ao seu personagem: crie sua ficha.", "Criar ficha", new_campaign_character_sheet_path(@campaign) ] if sheet.nil?
    return [ "Sua ficha ainda está em criação.", "Continuar criação", edit_campaign_character_sheet_path(@campaign) ] unless sheet.creation_completed?
    if @campaign.in_progress?
      event = sheet.assimilation_events.where(status: [ :awaiting_roll, :awaiting_cards, :shopping ]).order(:id).first
      return [ "Há uma Assimilação aguardando você.", "Continuar evento", campaign_assimilation_event_path(@campaign, event) ] if event
    end
    nil
  end

  def pluralize_pt(count, singular, plural)
    "#{count} #{count == 1 ? singular : plural}"
  end
end
