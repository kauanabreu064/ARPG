require "application_system_test_case"
require "test_helpers/shop_test_helper"

# Veias ao fundo da ficha (sheet_veins.js): surgem conforme o dano e somem com a Saúde cheia.
class SheetVeinsTest < ApplicationSystemTestCase
  include ShopTestHelper

  setup { prepare_shop }

  VISIBLE_VEINS = <<~JS.freeze
    [...document.querySelectorAll(".sheet-injury-atmosphere .vein-core")]
      .filter((path) => Number(getComputedStyle(path).opacity) > 0.05).length
  JS

  test "ficha ferida mostra veias; quanto mais dano, mais veias" do
    @sheet.update!(health_points: (@sheet.maximum_health * 0.6).round)
    log_in @member.user.email_address
    visit campaign_character_sheet_path(@campaign)
    assert_selector ".sheet-injury-atmosphere.has-veins svg"
    sleep 1.8 # a transição de --injury leva 1,6s
    some = page.evaluate_script(VISIBLE_VEINS)

    @sheet.update!(health_points: 1)
    visit campaign_character_sheet_path(@campaign)
    assert_selector ".sheet-injury-atmosphere.has-veins svg"
    sleep 1.8
    many = page.evaluate_script(VISIBLE_VEINS)

    assert_operator some, :>, 0
    assert_operator many, :>, some * 2
  end

  test "Saúde cheia não mostra veias" do
    @sheet.update!(health_points: @sheet.maximum_health)
    log_in @member.user.email_address
    visit campaign_character_sheet_path(@campaign)
    assert_selector ".sheet-injury-atmosphere.has-veins svg"
    sleep 1.8
    assert_equal 0, page.evaluate_script(VISIBLE_VEINS)
  end

  test "desenho clássico mantém o brilho antigo, sem veias" do
    @sheet.update!(health_points: 1)
    log_in @member.user.email_address
    visit campaign_character_sheet_path(@campaign, visual: "classic")
    assert_selector ".sheet-injury-atmosphere"
    assert_no_selector ".sheet-injury-atmosphere.has-veins"
  end
end
