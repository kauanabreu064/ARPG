require "test_helper"

class SheetVisualTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @sheet = @membership.character_sheet
    @sheet.update!(
      name: "Exploradora Lia", age: 30, initial_equipment_package: "sobrevivente", generation: :pre_collapse,
      significant_event: "Travessia do colapso", occupation: "Mecânica",
      influence: 2, perception: 2, potency: 2,
      biology: 2, erudition: 2, engineering: 1, geography: 1, medicine: 1,
      personal_purposes_attributes: [ { description: "Encontrar minha família" } ],
      creation_completed: true
    )
    sign_in_as(@membership.user)
  end

  test "a ficha usa o Arquivo Biológico por padrão e expõe o nível de Assimilação como variável" do
    @sheet.update_columns(assimilation_level: 7, determination_level: 3, assimilation_points: 2, determination_points: 3)
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "body.sheet-a"
    assert_select "main#ficha[data-level='7'][style*='--lv: 7']"
    assert_select "[data-ficha-state][data-level='7']"
    assert_select ".a-stamp [data-ficha-stamp]", text: "Transformação avançada"
    assert_select "svg.a-defs #a-membrane-3"
    # micélio ao fundo: nível 7 → força (7 - 1) / 9 × 0,97 + 0,03
    assert_select ".sheet-assimilation-growth[data-growth-seed='#{@sheet.id}'][style*='--asm-strength: 0.677']", count: 1
  end

  test "o nível vem do nível de Assimilação e não dos pontos disponíveis" do
    @sheet.update_columns(assimilation_level: 2, determination_level: 8, assimilation_points: 0, determination_points: 8)
    get campaign_character_sheet_url(@campaign)
    assert_select "main#ficha[data-level='2']"
  end

  test "?visual=classic preserva o desenho anterior para comparação" do
    get campaign_character_sheet_url(@campaign, visual: "classic")
    assert_response :success
    assert_select "body.sheet-a", count: 0
    assert_select "body.completed-sheet-page"
    assert_select ".sheet-assimilation-growth", count: 0
    assert_select ".sheet-tug-track"
    %w[#ficha .a-stamp .tug-division .a-sec-head svg.a-defs [data-motion-toggle]].each { |selector| assert_select selector, count: 0 }
  end

  test "o Cabo de Guerra mantém dez segmentos opostos e marca o território de cada limite" do
    @campaign.update!(status: :in_progress)
    @sheet.update_columns(assimilation_level: 6, determination_level: 4, assimilation_points: 3, determination_points: 2)
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-tug .tug-symbol-pair", count: 10
    assert_select ".sheet-tug .tug-symbol-button[data-resource-position]", count: 20
    assert_select ".sheet-tug .tug-division", count: 1
    # Determinação só pode ocupar as 4 primeiras posições; Assimilação, as 6 últimas.
    assert_select ".sheet-tug .tug-symbol-button[data-resource-position='determination_points']:not([disabled])", count: 4
    assert_select ".sheet-tug .tug-symbol-button[data-resource-position='assimilation_points']:not([disabled])", count: 6
  end

  test "na leitura, os segmentos fora do território recebem a marca tug-out" do
    @campaign.update!(status: (Campaign.statuses.keys - [ "in_progress" ]).first)
    @sheet.update_columns(assimilation_level: 6, determination_level: 4)
    get campaign_character_sheet_url(@campaign)
    assert_select ".sheet-tug-track svg path.tug-red.tug-out", count: 6
    assert_select ".sheet-tug-track svg path.tug-blue.tug-out", count: 4
  end

  test "o botão de adicionar item e o botão de movimento continuam na ficha" do
    @campaign.update!(status: :in_progress)
    get campaign_character_sheet_url(@campaign)
    assert_select "button.inventory-add-trigger[data-inventory-add-open]", count: 1
    assert_select "dialog.inventory-catalog-dialog form"
    assert_select "button[data-motion-toggle]", count: 1
  end

  test "a carta de mutação tem cara de carta: arte do Aspecto, medalhões, faixa e escada de mutações" do
    event = AssimilationEvent.create!(
      character_sheet: @sheet, kind: :advancement, level: 3, status: :completed, started_by_id: @membership.user_id,
      request_token: SecureRandom.uuid, before_levels: {}, after_levels: {}, symbols: { "A" => 1, "B" => 0, "C" => 0 }, spent: { "A" => 1, "B" => 0, "C" => 0 }
    )
    mutation = AssimilationCatalog::MUTATIONS.fetch("2F:1")
    @sheet.acquired_mutations.create!(assimilation_event: event, mutation_key: "2F:1", name: mutation["name"], card_name: mutation["card_name"],
                                      cost: mutation["cost"], description: mutation["description"], bonuses: mutation["bonuses"] || {}, request_token: SecureRandom.uuid)
    get campaign_character_sheet_url(@campaign)
    assert_select "#mutations .sheet-mutation-card.mc-card[tabindex='0'][data-mutation-category='F'][data-tier='1']", count: 1
    assert_select ".mc-card .mc-name", text: mutation["name"]
    assert_select ".mc-card .mc-cost .mc-sym[data-symbol='A'] svg.rule-sym", minimum: 1
    assert_select ".mc-card .mc-ladder li.is-current.is-owned", count: 1
    assert_select ".mc-card .mc-ladder li", count: AssimilationCatalog::CARDS.fetch("2F").fetch("mutations").size
    assert_select ".mc-card .mc-art img[src*='mutations/ligeiro']", count: 1
    assert_select ".mc-card .mc-medal.mc-suit svg", count: 1
    assert_select ".mc-card .mc-medal.mc-rank", text: "2"
    assert_select ".mc-card .mc-aspect", text: /Assimilação Reativa/
    assert_select ".mutation-wild-aura", count: 1
    # Carta viva: o degrau vira --g (1º de 6 = 0,12) e a arte própria da mutação não usa o recorte do Aspecto
    assert_select ".mc-card.mc-living[data-card-key='2F'][style*='--g: 0.12']", count: 1
    assert_select ".mc-card.has-cut", count: 0
    assert_select ".mc-card .mc-art-cut", count: 0
  end

  test "Carta viva: a arte do Aspecto ganha o recorte do assunto e o degrau mais alto cresce por inteiro" do
    event = AssimilationEvent.create!(
      character_sheet: @sheet, kind: :advancement, level: 3, status: :completed, started_by_id: @membership.user_id,
      request_token: SecureRandom.uuid, before_levels: {}, after_levels: {}, symbols: { "A" => 1, "B" => 0, "C" => 0 }, spent: { "A" => 1, "B" => 0, "C" => 0 }
    )
    tiers = AssimilationCatalog::CARDS.fetch("7F").fetch("mutations")
    mutation = AssimilationCatalog::MUTATIONS.fetch(tiers.last.fetch("key"))
    @sheet.acquired_mutations.create!(assimilation_event: event, mutation_key: mutation["key"], name: mutation["name"], card_name: mutation["card_name"],
                                      cost: mutation["cost"], description: mutation["description"], bonuses: mutation["bonuses"] || {}, request_token: SecureRandom.uuid)
    get campaign_character_sheet_url(@campaign)
    assert_select ".mc-card.mc-living.has-cut[data-card-key='7F'][style*='--g: 1.0']", count: 1
    assert_select ".mc-card .mc-art img[src*='cards/7F']", count: 1
    assert_select ".mc-card .mc-art img.mc-art-cut[src*='cards/cut/7F']", count: 1
  end

  test "recortes existem só para Aspectos com assunto separado do fundo" do
    with_cut = AssimilationCatalog::CARDS.keys.select { |key| AssimilationCatalog.card_cut(key) }
    assert_equal 35, with_cut.size
    assert_empty with_cut.select { |key| key.end_with?("I") }, "paisagens de Paus não têm recorte"
    assert_nil AssimilationCatalog.card_cut("2G"), "texturas de fundo inteiro não têm recorte"
  end

  test "cada um dos 52 Aspectos tem arte original; a arte por mutação só vale quando o manifesto aponta um arquivo existente" do
    assert_equal 52, AssimilationCatalog::CARDS.size
    missing = AssimilationCatalog::CARDS.keys.reject { |card_key| AssimilationCatalog.card_art(card_key) }
    assert_empty missing
    assert_nil AssimilationCatalog.card_art("XX")
    assert_equal "mutations/ligeiro.webp", AssimilationCatalog.art("2F:1")
    assert_nil AssimilationCatalog.art("3F:1")
    assert_nil AssimilationCatalog.art("nao-existe")
  end

  test "sem mutações, o estado vazio é editorial" do
    get campaign_character_sheet_url(@campaign)
    assert_select "#mutations .mutation-empty p", text: "Nenhuma mutação registrada."
  end
end
