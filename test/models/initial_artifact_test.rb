require "test_helper"

class InitialArtifactTest < ActiveSupport::TestCase
  setup do
    @sheet = character_sheets(:one)
    @campaign = @sheet.campaign_membership.campaign
    @campaign.update!(initial_equipment_extras_allowed: true, initial_equipment_scarcity_limit: 1)
  end

  test "records a predefined artifact without spending experience" do
    @sheet.update!(initial_artifact_key: "faca_combate")
    assert_equal "Faca de Combate", @sheet.reload.initial_artifact["name"]
    assert_equal [ "Ágil" ], @sheet.initial_artifact["traits"]
    assert_equal 7, @sheet.experience_points
  end

  test "does not combine artifact and ordinary extras" do
    @sheet.assign_attributes(initial_artifact_key: "faca_combate", initial_extra_equipment_keys: %w[faca])
    assert_not @sheet.valid?
    @sheet.initial_extra_equipment_keys = []
    assert @sheet.valid?
  end

  test "relic bypasses scarcity but never bypasses master permission" do
    @sheet.initial_artifact_key = "katana"
    assert_not @sheet.valid?
    @sheet.characteristic_keys = %w[reliquia]
    assert @sheet.save
    assert_equal 5, @sheet.experience_points
    @campaign.update!(initial_equipment_extras_allowed: false)
    assert_not @sheet.valid?
  end

  test "unknown artifacts are rejected and no artifact is optional" do
    @sheet.initial_artifact_key = "inventado"
    assert_not @sheet.valid?
    @sheet.initial_artifact_key = ""
    assert @sheet.valid?
  end
end
