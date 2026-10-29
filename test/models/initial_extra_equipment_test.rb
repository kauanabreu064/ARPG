require "test_helper"

class InitialExtraEquipmentTest < ActiveSupport::TestCase
  setup do
    @sheet = character_sheets(:one)
    @campaign = @sheet.campaign_membership.campaign
    @campaign.update!(initial_equipment_extras_allowed: true, initial_equipment_scarcity_limit: 2)
  end

  test "stores up to three permitted items without charging experience" do
    @sheet.update!(initial_extra_equipment_keys: %w[faca corda curativos])
    assert_equal 3, @sheet.reload.initial_extra_equipment.size
    assert_equal 7, @sheet.experience_points
  end

  test "each repeated copy counts toward the limit" do
    @sheet.update!(initial_extra_equipment_keys: %w[faca faca faca])
    assert_equal 3, @sheet.reload.initial_extra_equipment.size
    assert_not @sheet.update(initial_extra_equipment_keys: %w[faca faca faca faca])
    assert_equal 3, @sheet.reload.initial_extra_equipment.size
  end

  test "rejects unknown malformed and above ceiling choices" do
    [ nil, {}, [ "inventado" ], [ "bussola" ], [ { name: "Faca", scarcity: 0 } ] ].each do |value|
      @sheet.initial_extra_equipment_keys = value
      assert_not @sheet.valid?
    end
  end

  test "disabled extras block a draft but an empty selection is optional" do
    @campaign.update!(initial_equipment_extras_allowed: false)
    @sheet.initial_extra_equipment_keys = %w[faca]
    assert_not @sheet.valid?
    @sheet.initial_extra_equipment_keys = []
    assert @sheet.valid?
  end
end
