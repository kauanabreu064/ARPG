require "application_system_test_case"
require "test_helpers/shop_test_helper"

# Fundo vivo da ficha (sheet_veins.js): veias surgem conforme o dano; micélio cresce com o nível de Assimilação.
class SheetVeinsTest < ApplicationSystemTestCase
  include ShopTestHelper

  setup { prepare_shop }

  VISIBLE_VEINS = <<~JS.freeze
    [...document.querySelectorAll(".sheet-injury-atmosphere .sg-core")]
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

  VISIBLE_HYPHAE = <<~JS.freeze
    [...document.querySelectorAll(".sheet-assimilation-growth .sg-core")]
      .filter((path) => Number(getComputedStyle(path).opacity) > 0.05).length
  JS

  test "o micélio cresce com o nível de Assimilação" do
    @sheet.update!(health_points: @sheet.maximum_health)
    @sheet.update_columns(assimilation_level: 2, determination_level: 8)
    log_in @member.user.email_address
    visit campaign_character_sheet_path(@campaign)
    assert_selector ".sheet-assimilation-growth .sg-net.is-myc svg"
    sleep 2.4 # a transição de --asm leva 2,2s
    low = page.evaluate_script(VISIBLE_HYPHAE)

    @sheet.update_columns(assimilation_level: 9, determination_level: 1)
    visit campaign_character_sheet_path(@campaign)
    assert_selector ".sheet-assimilation-growth .sg-net.is-myc svg"
    sleep 2.4
    high = page.evaluate_script(VISIBLE_HYPHAE)

    assert_operator low, :>, 0
    assert_operator high, :>, low * 3
  end

  test "desenho clássico mantém o brilho antigo, sem veias" do
    @sheet.update!(health_points: 1)
    log_in @member.user.email_address
    visit campaign_character_sheet_path(@campaign, visual: "classic")
    assert_selector ".sheet-injury-atmosphere"
    assert_no_selector ".sheet-injury-atmosphere.has-veins"
  end
end
