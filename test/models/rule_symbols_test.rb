require "test_helper"

class RuleSymbolsTest < ActiveSupport::TestCase
  test "expands result symbols and preserves Portuguese articles" do
    assert_equal "A pele permite transformar uma Adaptação em um Sucesso.", RuleSymbols.text("A pele permite transformar uma B em um A.")
    assert_equal "Anule 2 Pressões e adicione 2 Sucessos e Adaptação.", RuleSymbols.text("Anule CC e adicione AAB.")
    assert_equal "Anule todas as Pressões.", RuleSymbols.text("Anule todas as C.")
    assert_equal "A não ser que o teste tenha Sucesso.", RuleSymbols.text("A não ser que o teste tenha A.")
  end

  test "old acquired descriptions and characteristic catalog use full names" do
    assert_equal "Gaste uma Adaptação.", AssimilationCatalog.display_description("name" => "Legada", "card_name" => "Legada", "description" => "Gaste uma B.")
    assert_includes Characteristic::DESCRIPTIONS.fetch("pegada_forte").fetch("description"), "uma Adaptação em um Sucesso"
    assert_not HealthReference::DETAILS.values.any? { |text| text.match?(/\([ABC]+\)/) }
  end
end
