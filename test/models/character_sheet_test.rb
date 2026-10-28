require "test_helper"

class CharacterSheetTest < ActiveSupport::TestCase
  %i[
    influence perception potency reaction resolution sagacity
    biology erudition engineering geography medicine security
    weapons athletics expression stealth manufacturing survival
    determination_level assimilation_level
  ].each do |attribute|
    [ false, true ].each do |completing|
      test "blank #{attribute} is invalid when creation_completed is #{completing}" do
        sheet = CharacterSheet.new(
          campaign_membership: campaign_memberships(:one),
          creation_completed: completing,
          attribute => ""
        )

        assert_not sheet.valid?
        assert sheet.errors.added?(attribute, :inclusion, value: nil)
      end
    end
  end

  test "blank resource levels remain validation errors when points are present" do
    sheet = character_sheets(:one)
    sheet.assign_attributes(
      determination_level: "", assimilation_level: "",
      determination_points: 1, assimilation_points: 1,
      potency: "", resolution: "", health_points: 1
    )

    assert_not sheet.valid?
    %i[determination_level assimilation_level potency resolution].each do |attribute|
      assert sheet.errors[attribute].present?
    end
  end
end
