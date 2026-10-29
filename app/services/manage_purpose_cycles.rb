class ManagePurposeCycles
  class Error < StandardError; end

  def self.authorize!(campaign, actor, master: false)
    member = campaign.campaign_memberships.find_by!(user: actor)
    raise ActiveRecord::RecordNotFound if master && !member.master?
    raise Error, "A campanha precisa estar em andamento." unless campaign.in_progress?
    member
  end

  def self.fulfill(campaign:, actor:, reference:)
    campaign.with_lock do
      authorize!(campaign, actor, master: true)
      purpose = campaign.current_purpose_records.find { |item| item.reference == reference }
      raise ActiveRecord::RecordNotFound unless purpose
      next purpose if purpose.fulfilled?
      purpose.update!(fulfilled_at: Time.current, fulfilled_by: actor)
      activity(campaign, actor, "Propósito cumprido", reference: reference, description: purpose.description)
      purpose
    end
  end

  def self.start(campaign:, actor:, token:)
    campaign.with_lock do
      authorize!(campaign, actor, master: true)
      raise Error, "Identificador de operação inválido." unless token.to_s.match?(ManageAssimilation::UUID)
      existing = campaign.purpose_cycles.find_by(request_token: token)
      next existing if existing
      raise Error, "Conclua as adesões do ciclo aberto antes de iniciar outro." if campaign.purpose_cycles.where(status: [ :proposing, :choosing ]).exists?
      fulfilled = campaign.current_purpose_records.select { |purpose| purpose.fulfilled? && purpose.renewed_in_cycle_id.nil? }
      raise Error, "Registre um propósito cumprido antes de abrir o próximo ciclo." if fulfilled.empty?
      members = campaign.campaign_memberships.includes(:character_sheet).select { |member| member.master? || member.character_sheet&.creation_completed? }
      raise Error, "O ciclo precisa de mestre e jogador com ficha concluída." unless members.any?(&:master?) && members.any?(&:player?)
      number = (campaign.purpose_cycles.maximum(:number) || 1) + 1
      cycle = campaign.purpose_cycles.create!(started_by: actor, request_token: token, number: number)
      members.each { |member| cycle.participants.create!(campaign_membership: member, role: member.role) }
      fulfilled.each { |purpose| purpose.update!(renewed_in_cycle: cycle) }
      activity(campaign, actor, "Ciclo #{number} iniciado", fulfilled: fulfilled.map(&:reference), participants: members.map(&:id))
      cycle
    end
  end

  def self.change(cycle:, actor:, operation:, attributes:)
    campaign = cycle.campaign
    campaign.with_lock do
      member = authorize!(campaign, actor)
      cycle.reload
      participant = cycle.participants.find_by!(campaign_membership: member)
      values = attributes.to_h.stringify_keys
      case operation
      when "propose"
        raise Error, "A proposta deste participante já foi enviada." if participant.submitted_at.present?
        raise Error, "O ciclo não está recebendo propostas." unless cycle.proposing?
        participant.update!(description: values.fetch("description", "").to_s.strip, submitted_at: Time.current)
        label = "Proposta enviada ao ciclo #{cycle.number}"
        details = { cycle_id: cycle.id, reference: participant.reference, description: participant.description }
      when "choose"
        raise ActiveRecord::RecordNotFound unless participant.player?
        raise Error, "Aguarde todas as propostas e confirme uma única adesão." unless cycle.choosing? && participant.confirmed_at.nil?
        target = eligible_target(cycle, participant, values["proposal_id"])
        participant.update!(selected_participant: target, confirmed_at: Time.current)
        label = "Adesão confirmada no ciclo #{cycle.number}"
        details = { proposal: target.reference, own: participant.reference, description: target.description }
      when "replace"
        raise Error, "A substituição só está disponível para seu propósito inerte após todas as adesões e antes do próximo ciclo." unless participant.can_replace_own_purpose?
        target = eligible_target(cycle, participant, values["proposal_id"])
        raise Error, "Escolha uma proposta diferente da adesão já confirmada." if target.id == participant.selected_participant_id
        participant.update!(replacement_participant: target)
        label = "Propósito inerte substituído no ciclo #{cycle.number}"
        details = { previous: participant.reference, replacement: target.reference, description: target.description }
      else
        raise Error, "Operação inválida."
      end
      cycle.refresh_phase!
      activity(campaign, actor, label, details)
      participant
    end
  end

  def self.eligible_target(cycle, participant, id)
    target = cycle.participants.where.not(submitted_at: nil).find(id)
    raise Error, "Escolha a proposta de outro participante que ainda não foi cumprida." if target.id == participant.id || target.fulfilled?
    target
  end

  def self.activity(campaign, actor, label, details)
    campaign.purpose_activity_entries.create!(actor: actor, actor_name: actor.email_address, event_label: label, details: details)
  end
end
