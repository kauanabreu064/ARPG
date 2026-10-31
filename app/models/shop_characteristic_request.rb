class ShopCharacteristicRequest < ApplicationRecord
  belongs_to :character_sheet
  belongs_to :requested_by, class_name: "User"
  belongs_to :reviewed_by, class_name: "User", optional: true
  enum :status, { pending: 0, approved: 1, rejected: 2, purchased: 3 }

  validates :item_key, inclusion: { in: Characteristic::CATALOG.keys - [ "estagio_avancado" ] }
  validates :sense, inclusion: { in: Characteristic::SENSES.keys }, if: -> { item_key == "sentido_agucado" }

  def item_name
    Characteristic::CATALOG.fetch(item_key).fetch("name")
  end

  def self.request_for(sheet:, actor:, item_key:, sense:)
    sheet.with_lock do
      ExperienceShop.authorize_player!(sheet, actor)
      raise ExperienceShop::Error, "Você já possui essa Característica." if sheet.all_characteristic_keys.include?(item_key)

      existing = where(character_sheet: sheet, item_key: item_key, status: [ :pending, :approved ]).first
      next existing if existing

      create!(character_sheet: sheet, requested_by: actor, item_key: item_key,
        sense: item_key == "sentido_agucado" ? sense : nil)
    end
  end

  def review_by(actor:, decision:)
    character_sheet.with_lock do
      reload
      campaign = character_sheet.campaign_membership.campaign
      raise ActiveRecord::RecordNotFound unless campaign.campaign_memberships.find_by(user: actor)&.master?
      raise ExperienceShop::Error, "A campanha precisa estar em andamento." unless campaign.in_progress?
      raise ExperienceShop::Error, "Este pedido já foi analisado." unless pending?
      raise ExperienceShop::Error, "Decisão inválida." unless %w[approve reject].include?(decision)

      update!(status: decision == "approve" ? :approved : :rejected, reviewed_by: actor, reviewed_at: Time.current)
      if decision == "approve"
        ExperienceShop.buy(sheet: character_sheet, actor: requested_by, recorded_by: actor, attributes: {
          kind: "characteristic", item_key: item_key, characteristic_request_id: id,
          expected_cost: Characteristic::CATALOG.fetch(item_key).fetch("cost"), request_token: SecureRandom.uuid
        })
        reload
      end
    end
  end
end
