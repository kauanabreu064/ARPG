require "application_system_test_case"
require_relative "../test_helpers/assimilation_test_helper"

# Mesa do mestre com a campanha em andamento: recursos dos jogadores e evento de Assimilação.
class MasterTableTest < ApplicationSystemTestCase
  include AssimilationTestHelper

  setup { prepare_shop }

  test "player resource and Tug of War limit buttons keep their contents inside the box" do
    log_in @master.user.email_address
    [ [ 1400, 1400 ], [ 800, 900 ], [ 375, 812 ] ].each do |width, height|
      with_viewport(width, height) do
        visit campaign_path(@campaign)
        assert_selector ".master-player-tug-levels button", count: 2

        overflow = overflowing_children(".master-player-resources .master-player-resource, .master-player-tug-levels button")
        assert_empty overflow, "conteúdo vazando a #{width}px: #{overflow.join(", ")}"
      end
    end
  end

  test "dice formula uses lining numerals in the serif face" do
    event = start_assimilation

    log_in @master.user.email_address
    visit campaign_assimilation_event_path(@campaign, event)
    formula = find(".assimilation-dice-instruction strong", text: "d12")

    assert_includes formula.evaluate_script("getComputedStyle(this).fontFeatureSettings"), "lnum"
  end
end
