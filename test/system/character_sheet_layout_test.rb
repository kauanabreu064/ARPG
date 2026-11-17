require "application_system_test_case"
require "test_helpers/shop_test_helper"

class CharacterSheetLayoutTest < ApplicationSystemTestCase
  include ShopTestHelper

  setup { prepare_shop }

  # Os rótulos de recursos não quebram linha; ao lado do retrato a coluna estreita os fazia invadir a vizinha.
  test "resource labels stay inside their column at every width" do
    log_in @member.user.email_address
    visit campaign_character_sheet_path(@campaign)
    assert_selector ".sheet-profile-vitals dt", text: /determinação/i

    [ [ 1400, 1000 ], [ 887, 905 ], [ 760, 900 ], [ 375, 812 ] ].each do |width, height|
      with_viewport(width, height) do
        leaks = page.evaluate_script(<<~JS)
          [...document.querySelectorAll(".sheet-profile-vitals dt")].filter((dt) => {
            const range = document.createRange();
            range.selectNodeContents(dt);
            return range.getBoundingClientRect().right > dt.parentElement.getBoundingClientRect().right + 1;
          }).map((dt) => dt.textContent.trim())
        JS
        assert_empty leaks, "rótulos vazando da coluna em #{width}px"
      end
    end
  end
end
