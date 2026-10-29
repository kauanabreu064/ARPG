module ShopTestHelper
  def prepare_shop
    @member = campaign_memberships(:one)
    @campaign = @member.campaign
    @campaign.in_progress!
    @master = @campaign.campaign_memberships.create!(user: users(:two), role: :master)
    @sheet = @member.character_sheet
    @sheet.update!(name: "Lia", age: 30, generation: :pre_collapse,
      occupation: "Mecânica", significant_event: "Colapso", initial_equipment_package: "nomade",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      characteristic_keys: %w[piloto],
      personal_purposes_attributes: [ { description: "Abrigo" } ], creation_completed: true)
    @sheet.update!(experience_points: 100)
  end

  def buy_level(key, token: SecureRandom.uuid, level: @sheet.reload.aptitude_value(key))
    ExperienceShop.buy(sheet: @sheet.reload, actor: @member.user,
      attributes: { kind: "aptitude", item_key: key, request_token: token, expected_level: level })
  end

  def request_trait(key, sense: nil)
    ShopCharacteristicRequest.request_for(sheet: @sheet.reload, actor: @member.user, item_key: key, sense: sense)
  end

  def buy_trait(request, token: SecureRandom.uuid)
    ExperienceShop.buy(sheet: @sheet.reload, actor: @member.user, attributes: {
      kind: "characteristic", item_key: request.item_key, request_token: token,
      characteristic_request_id: request.id, expected_cost: Characteristic::CATALOG.fetch(request.item_key).fetch("cost")
    })
  end
end
