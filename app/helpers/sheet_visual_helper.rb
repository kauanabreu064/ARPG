# Apresentação da ficha ("Arquivo Biológico"): o Nível de Assimilação (0–10) vira variáveis CSS
# contínuas. Nada aqui altera regras ou dados da ficha.
module SheetVisualHelper
  SUIT_PATHS = {
    "F" => "M12 21s-8-5.2-8-11a4.5 4.5 0 0 1 8-2.7A4.5 4.5 0 0 1 20 10c0 5.8-8 11-8 11z",
    "G" => "M12 2l8 10-8 10-8-10z",
    "H" => "M12 2c3 4.5 8 7 8 11.2a4.3 4.3 0 0 1-7.2 3.2c.3 2 .9 3.6 2.2 5.1H9c1.3-1.5 1.9-3.1 2.2-5.1A4.3 4.3 0 0 1 4 13.2C4 9 9 6.5 12 2z",
    "I" => "M12 2.5a4.2 4.2 0 0 1 3.4 6.7 4.2 4.2 0 1 1-2.7 7.1c.2 2 .8 3.5 2 5.2H9.3c1.2-1.7 1.8-3.2 2-5.2a4.2 4.2 0 1 1-2.7-7.1A4.2 4.2 0 0 1 12 2.5z"
  }.freeze
  STAMPS = [ [ 2, "Estável" ], [ 4, "Em observação" ], [ 6, "Alterações visíveis" ], [ 8, "Transformação avançada" ], [ 10, "Estado crítico" ] ].freeze

  # `?visual=classic` mostra o desenho anterior da ficha, para comparação.
  def sheet_visual_a?
    params[:visual] != "classic"
  end

  def sheet_visual_level(sheet)
    level = sheet.assimilation_level.to_i.clamp(0, 10)
    level = params[:preview_assimilation].to_i.clamp(0, 10) if Rails.env.development? && params[:preview_assimilation].present?
    level
  end

  # Força do micélio no fundo (0..1): o nível 1 já mostra um começo nos cantos; o 10 toma o fundo inteiro.
  # Igual a asmStrength em sheet_veins.js.
  def sheet_growth_strength(sheet)
    level = sheet_visual_level(sheet)
    level <= 0 ? 0 : ((level - 1) / 9.0 * 0.97 + 0.03).round(3)
  end

  def sheet_stamp(sheet)
    STAMPS.find { |maximum, _label| sheet_visual_level(sheet) <= maximum }.last
  end

  def ficha_attributes(sheet)
    level = sheet_visual_level(sheet)
    { data: { level: level, health: sheet.health_level, pressure: sheet.assimilation_pressure.to_i }, style: "--lv: #{level};" }
  end

  # Símbolos de regra do livro (desenhados aqui): Sucesso = rosto redondo, Adaptação = cabeça de cervo, Pressão = cabeça de felino.
  RULE_SYMBOLS = {
    "A" => [ %(<g fill="none" stroke="currentColor" stroke-width="1.35" stroke-linecap="round"><path d="M10.3 5.6 8.7 2.8M13.7 5.6l1.6-2.8M6 9.2 2.6 7.6M5.6 13.4H2M6 17.6l-3 2M18 9.2l3.4-1.6M18.4 13.4H22M18 17.6l3 2"/></g>), %(<path fill-rule="evenodd" d="M12 5.4c3.7 0 6.3 3.3 6.3 7.7 0 4.1-2.6 7.3-6.3 7.3s-6.3-3.2-6.3-7.3c0-4.4 2.6-7.7 6.3-7.7zM9.1 10.2c-.9 0-1.5.6-1.5 1.3.9.3 2 .3 2.9 0 0-.7-.5-1.3-1.4-1.3zM14.9 10.2c.9 0 1.5.6 1.5 1.3-.9.3-2 .3-2.9 0 0-.7.5-1.3 1.4-1.3zM12 13.2c-.9 0-1.5.7-1.5 1.5s.6 1.5 1.5 1.5 1.5-.7 1.5-1.5-.6-1.5-1.5-1.5zM9.4 17.6a.6.6 0 1 0 0 1.2.6.6 0 0 0 0-1.2zM14.6 17.6a.6.6 0 1 0 0 1.2.6.6 0 0 0 0-1.2z"/>) ],
    "B" => [ %(<g fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M9.2 10C7.4 8.4 6.4 6 6.2 2.8M7 7.2 3.6 6.6M6.4 4.8 3.4 3.4M8.4 8.6 9.2 4.6M14.8 10c1.8-1.6 2.8-4 3-7.2M17 7.2l3.4-.6M17.6 4.8l3-1.4M15.6 8.6l-.8-4"/></g>), %(<path d="M7.4 11.4 3.8 11l2.4 3zM16.6 11.4l3.6-.4-2.4 3zM8.6 9.8h6.8l1.4 2.2-1.6 4.2-1.1 5.1h-3.2l-1.1-5.1-1.6-4.2z"/>) ],
    "C" => [ %(<path fill-rule="evenodd" d="M2.2 2.8 8 5.6l4-1.2 4 1.2 5.8-2.8-2 6 2.4 3.2-2.2 1.6 1.4 4.6-3.6-1-1.6 4.6L12 19.6l-4 2-1.6-4.6-3.6 1 1.4-4.6-2.2-1.6L4.2 8.8zM6.2 11.4l4.2 1.4-1.2 1.8zM17.8 11.4l-4.2 1.4 1.2 1.8z"/>) ]
  }.freeze

  # Arquivos oficiais autorizados: coloque A.svg, B.svg e C.svg (ou .png/.webp, silhueta sobre fundo transparente)
  # em app/assets/images/symbols/. Quando existirem, substituem os marcadores provisórios abaixo em toda a ficha.
  SYMBOL_FILE_EXTENSIONS = %w[svg png webp].freeze

  def official_symbol_file(symbol)
    SYMBOL_FILE_EXTENSIONS.each do |extension|
      file = "symbols/#{symbol}.#{extension}"
      return file if Rails.root.join("app/assets/images", file).exist?
    end
    nil
  end

  def rule_symbol_icon(symbol, name = nil)
    label = name || RuleSymbols::NAMES[symbol.to_s]
    if (file = official_symbol_file(symbol.to_s))
      return tag.span(class: "rule-sym rule-sym--file", role: "img", aria: { label: label }, style: "--sym: url('#{asset_path(file)}')")
    end

    paths = RULE_SYMBOLS[symbol.to_s]
    return "".html_safe unless paths

    tag.svg(paths.join.html_safe, class: "rule-sym", viewBox: "0 0 24 24", role: "img", aria: { label: name || RuleSymbols::NAMES[symbol.to_s] }, focusable: "false", fill: "currentColor")
  end

  # Texto de regra com os símbolos do livro no lugar dos marcadores {{A}} {{B}} {{C}}.
  def rule_text_html(text)
    ERB::Util.html_escape(text.to_s).gsub(/\{\{([ABC])\}\}/) do
      tag.span(rule_symbol_icon(Regexp.last_match(1)), class: "mc-sym mc-sym--inline", data: { symbol: Regexp.last_match(1) })
    end.html_safe
  end

  def rank_group(rank)
    rank.to_s == "A" ? "ace" : (%w[J Q K].include?(rank.to_s) ? "court" : "number")
  end

  def rank_pips(rank)
    rank.to_s.match?(/\A\d+\z/) ? rank.to_i : (rank.to_s == "A" ? 1 : 0)
  end

  def suit_icon(category)
    path = SUIT_PATHS[category]
    return "".html_safe unless path

    tag.svg(viewBox: "0 0 24 24", aria: { hidden: true }, focusable: "false") { tag.path(d: path) }
  end
end
