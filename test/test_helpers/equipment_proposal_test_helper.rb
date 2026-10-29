require_relative "shop_test_helper"

module EquipmentProposalTestHelper
  include ShopTestHelper

  def propose(**overrides)
    EquipmentProposal.submit(sheet: @sheet.reload, actor: @member.user,
      attributes: proposal_attributes.merge(overrides))
  end

  def proposal_attributes
    { name: "Lança de sucata", kind: "artifact", description: "Haste recuperada de uma antena.",
      effects: "Descrição livre: alcance combinado na mesa.", scarcity: 2, quality: 4, request_token: SecureRandom.uuid }
  end
end
