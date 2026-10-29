class ManageCamp
  class Error < StandardError; end

  def self.call(campaign:, actor:, operation:, revision:, attributes:, npc_id: nil, request_id: nil)
    campaign.with_lock do
      viewer = campaign.campaign_memberships.find_by!(user: actor)
      raise Error, "O acampamento só pode ser alterado durante a campanha em andamento." unless campaign.in_progress?
      master_operations = %w[base npc_create npc_update request_create request_update]
      raise ActiveRecord::RecordNotFound if master_operations.include?(operation) && !viewer.master?
      camp = campaign.camp || campaign.build_camp
      raise Error, "O acampamento mudou. Confira os dados atualizados antes de salvar." unless revision == camp.revision
      before = camp.snapshot
      values = attributes.to_h.stringify_keys
      case operation
      when "base"
        camp.assign_attributes(values.slice(*Camp::BASE_FIELDS))
        label = "Atributos da base atualizados"
      when "resources"
        camp.resources = values.slice(*Camp::RESOURCE_LABELS.keys).reject { |key, value| value.blank? }.transform_values do |value|
          value.to_s.match?(/\A\d+\z/) ? value.to_i : nil
        end
        label = "Reservas de recursos atualizadas"
      when "notes"
        camp.notes = values.fetch("notes", "")
        label = "Anotações do acampamento atualizadas"
      when "npc_create", "npc_update"
        camp.save! unless camp.persisted?
        npc = operation == "npc_create" ? camp.camp_npcs.build : camp.camp_npcs.find(npc_id)
        npc.update!(values.slice(*CampNpc::FIELDS))
        label = "NPC #{operation == 'npc_create' ? 'cadastrado' : 'atualizado'}: #{npc.name}"
      when "request_create", "request_update"
        npc = camp.camp_npcs.find(npc_id)
        request = operation == "request_create" ? npc.camp_npc_requests.build : npc.camp_npc_requests.find(request_id)
        allowed = operation == "request_create" ? %w[description] : %w[description status]
        request.update!(values.slice(*allowed))
        label = "Requisição #{operation == 'request_create' ? 'registrada' : 'atualizada'}: #{npc.name}"
      else
        raise Error, "Operação desconhecida."
      end
      camp.save!
      after = camp.reload.snapshot
      unless before == after
        camp.history_entries.create!(actor: actor, actor_name: actor.email_address, event_label: label,
          before_state: before, after_state: after)
      end
      camp
    end
  end
end
