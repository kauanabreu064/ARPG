require "test_helper"

class LocaleTest < ActiveSupport::TestCase
  test "interface messages default to Portuguese" do
    assert_equal :"pt-BR", I18n.default_locale
    request = ShopCharacteristicRequest.new(item_key: "")
    request.valid?
    assert request.errors.full_messages.any?
    assert_no_match(/can't be blank|is not included|must exist|Validation failed/i, request.errors.full_messages.join(" "))
    assert_equal "a, b e c", %w[a b c].to_sentence
  end
end
