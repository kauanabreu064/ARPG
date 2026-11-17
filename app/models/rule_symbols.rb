class RuleSymbols
  NAMES = { "A" => "Sucesso", "B" => "Adaptação", "C" => "Pressão" }.freeze
  PLURALS = { "A" => "Sucessos", "B" => "Adaptações", "C" => "Pressões" }.freeze

  # symbols: true devolve marcadores {{A}} {{B}} {{C}} (um por símbolo) para a ficha desenhar o ícone do livro.
  def self.text(value, symbols: false)
    source = value.to_s
    source.gsub(/\b[ABC]+\b/) do |token|
      match = Regexp.last_match
      prefix = source[0...match.begin(0)]
      suffix = source[match.end(0)..]
      article = token == "A" && (prefix.blank? || prefix.match?(/[.!?]\s*\z/)) &&
        suffix.match?(/\A\s+(?!(?:e|ou|adicional|em|no|ao|para)\b)[[:alpha:]]/i)
      next token if article

      plural = prefix.match?(/(?:\b(?:as|os|mais)|número de|quantidade de)\s*\z/i)
      token.chars.uniq.map do |symbol|
        count = token.count(symbol)
        next Array.new(count) { "{{#{symbol}}}" }.join(" ") if symbols

        count > 1 ? "#{count} #{PLURALS.fetch(symbol)}" : (plural ? PLURALS : NAMES).fetch(symbol)
      end.join(" e ")
    end
  end
end
