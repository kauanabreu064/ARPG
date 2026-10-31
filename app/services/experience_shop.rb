class ExperienceShop
  class Error < StandardError; end

  def self.authorize_player!(sheet, actor)
    member = sheet.campaign_membership
    raise ActiveRecord::RecordNotFound unless member.player? && member.user_id == actor.id
    unless sheet.creation_completed? && member.campaign.in_progress?
      raise Error, "A loja só está disponível para sua ficha concluída em campanha em andamento."
    end
  end

  def self.buy(sheet:, actor:, attributes:, recorded_by: actor)
    values = attributes.to_h.stringify_keys
    sheet.with_lock do
      authorize_player!(sheet, actor)
      token = values["request_token"].to_s
      raise Error, "Operação inválida. Abra a loja novamente." unless token.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/i)
      existing = sheet.shop_purchases.find_by(request_token: token)
      if existing
        same = existing.kind == values["kind"] && existing.item_key == values["item_key"]
        same &&= existing.characteristic_request_id.to_s == values["characteristic_request_id"].to_s if existing.kind == "characteristic"
        raise Error, "Esta operação já foi usada para outro investimento." unless same
        next existing
      end
      purchase = sheet.shop_purchases.build(kind: values["kind"], item_key: values["item_key"], request_token: token)
      before = CharacterSheetSnapshot.capture(sheet)
      case purchase.kind
      when "aptitude"
        key = purchase.item_key
        raise Error, "Escolha um Conhecimento ou uma Prática válida." unless InitialAptitudeAdvancement::APTITUDES.include?(key)
        level = sheet.aptitude_value(key)
        unless values["expected_level"].to_s == level.to_s
          raise Error, "O nível mudou. Confira os valores atualizados da loja antes de comprar."
        end
        raise Error, "O nível máximo é 5." if level >= 5
        purchase.assign_attributes(item_name: Characteristic::ATTRIBUTE_LABELS.fetch(key), cost: 2 * (level + 1), from_level: level, to_level: level + 1, campaign_step: sheet.campaign_upgrade_count(key) + 1)
        sheet.campaign_aptitude_upgrades = sheet.campaign_aptitude_upgrades.merge(key => sheet.campaign_upgrade_count(key) + 1)
      when "characteristic"
        request = sheet.shop_characteristic_requests.lock.find(values["characteristic_request_id"])
        raise Error, "A Característica precisa de aprovação do mestre." unless request.approved?
        raise Error, "O pedido não corresponde à Característica." unless request.item_key == purchase.item_key
        raise Error, "Você já possui essa Característica." if sheet.all_characteristic_keys.include?(purchase.item_key)
        raise Error, "Os requisitos não foram atendidos." unless Characteristic.eligible?(purchase.item_key, sheet)
        entry = Characteristic::CATALOG.fetch(purchase.item_key)
        unless values["expected_cost"].to_s == entry.fetch("cost").to_s
          raise Error, "Confira o custo atualizado antes de comprar."
        end
        purchase.assign_attributes(item_name: entry.fetch("name"), cost: entry.fetch("cost"), characteristic_request: request, sense: request.sense)
        sheet.campaign_characteristic_keys = sheet.campaign_characteristic_keys + [ purchase.item_key ]
        sheet.keen_sense = request.sense if purchase.item_key == "sentido_agucado"
      else
        raise Error, "Investimento inválido."
      end
      raise Error, "Saldo de XP insuficiente." if sheet.experience_points < purchase.cost
      sheet.experience_points -= purchase.cost
      sheet.save!
      purchase.save!
      purchase.characteristic_request&.update!(status: :purchased)
      record_history(sheet, recorded_by, before, purchase, "shop_purchase")
      purchase
    end
  end

  def self.refund(sheet:, actor:, purchase_id:)
    sheet.with_lock do
      authorize_player!(sheet, actor)
      purchase = sheet.shop_purchases.lock.find(purchase_id)
      raise Error, "Esta compra não está ativa para estorno." unless purchase.active?
      raise Error, "O saldo excederia a capacidade de armazenamento." if sheet.experience_points + purchase.cost > 2_147_483_647
      before = CharacterSheetSnapshot.capture(sheet)
      if purchase.kind == "aptitude"
        unless (purchase.campaign_step ? sheet.campaign_upgrade_count(purchase.item_key) == purchase.campaign_step : sheet.aptitude_value(purchase.item_key) - sheet.mutation_bonus(purchase.item_key) == purchase.to_level) && sheet.campaign_upgrade_count(purchase.item_key).positive?
          raise Error, "Desfaça primeiro os níveis posteriores deste atributo."
        end
        sheet.campaign_aptitude_upgrades = sheet.campaign_aptitude_upgrades.merge(purchase.item_key => sheet.campaign_upgrade_count(purchase.item_key) - 1)
      else
        raise Error, "Esta Característica não é uma compra ativa da campanha." unless sheet.campaign_characteristic_keys.include?(purchase.item_key)
        sheet.campaign_characteristic_keys = sheet.campaign_characteristic_keys - [ purchase.item_key ]
      end
      sheet.experience_points += purchase.cost
      sheet.save!
      purchase.update!(status: :refunded, refunded_at: Time.current)
      record_history(sheet, actor, before, purchase, "shop_refund")
      purchase
    end
  end

  def self.record_history(sheet, actor, before, purchase, event_type)
    after = CharacterSheetSnapshot.capture(sheet.reload)
    sheet.history_entries.create!(actor: actor, actor_name: actor.email_address, event_type: event_type,
      shop_purchase: purchase, before_snapshot: before, resource_changes: {},
      field_changes: CharacterSheetSnapshot.individual_changes(before, after))
  end
end
