class InstinctReference
  LEVEL_DESCRIPTIONS = {
    "influence" => [ "tem dificuldades sociais", "não se destaca", "é cativante e convincente", "é a estrela da festa em todas as festas", "capaz de inspirar e encantar ou de intimidar e dominar" ],
    "perception" => [ "não percebe detalhes óbvios, constantemente aérea", "percebe o que está ao seu redor, mas sem acuidade", "nota detalhes sutis e padrões com facilidade", "sentidos apurados, como os de um predador em alerta", "percebe tudo ao seu redor como um radar vivo" ],
    "potency" => [ "dificuldade em realizar esforços físicos", "consegue lidar com atividades físicas comuns", "capaz de feitos físicos respeitáveis", "mostra primor em força bruta e explosão muscular, capaz de superar obstáculos físicos extremos", "força poucas vezes vista na raça humana, capaz de realizar proezas físicas extraordinárias" ],
    "reaction" => [ "reflexos lentos e descoordenados", "reage dentro do esperado para situações comuns", "reage com velocidade acima da média", "reflexos quase instantâneos, como um felino", "reage antes mesmo de perceber o perigo, como um sexto sentido" ],
    "resolution" => [ "desiste facilmente diante de desafios", "mantém a calma em situações comuns", "resiste a pressões e persiste em seus objetivos", "quase imune a pressões psicológicas e físicas", "força de vontade inabalável, capaz de superar qualquer obstáculo" ],
    "sagacity" => [ "dificuldade em entender situações complexas", "compreende o básico, mas sem grandes sacadas", "consegue deduzir e interpretar informações com facilidade", "mente afiada, capaz de resolver problemas complexos rapidamente", "inteligência quase sobrenatural, capaz de prever e manipular situações com maestria" ]
  }.freeze

  ENTRIES = {
    "influence" => { name: "Influência", page: 45,
      description: "A capacidade dos Infectados de influenciar outras pessoas. Seu magnetismo pessoal, carisma, habilidade com palavras e liderança. Inclui a capacidade de intimidar ameaças e sua credibilidade. Pode ser testada em ações ou percepções de terceiros que envolvam aparência, olhares, cheiros, palavras, gestos e afins.",
      levels: %w[Tímida Equilibrada Persuasiva Magnética Líder] },
    "perception" => { name: "Percepção", page: 46,
      description: "Rege a capacidade sensorial dos Infectados, incluindo sentidos e atenção. Usado em testes para perceber nuances, notar detalhes, enxergar longas distâncias, identificar odores e até mesmo pontaria.",
      levels: %w[Distraída Atenta Perspicaz Aguçada Vigilante] },
    "potency" => { name: "Potência", page: 46,
      description: "Capacidade de exercer força física e resistir a pressões externas. Mede seu poder físico, incluindo a capacidade de realizar movimentos rápidos e potentes. É o atributo que define tanto a força bruta quanto a capacidade de tração e explosão, combinando potência muscular e agilidade dinâmica.",
      levels: %w[Fraca Funcional Forte Poderosa Titânica] },
    "reaction" => { name: "Reação", page: 47,
      description: "Instinto básico que mede a velocidade e precisão das reações dos Infectados. Geralmente é posto à prova em situações em que a personagem precise agir rapidamente e não tenha se preparado.",
      levels: %w[Lenta Esperta Ágil Veloz Relâmpago] },
    "resolution" => { name: "Resolução", page: 47,
      description: "Resistência física, resiliência mental e empenho. Representa a capacidade dos Infectados de resistir à pressão psicológica e suas resistências físicas e fisiológicas.",
      levels: %w[Vacilante Estável Determinada Inquebrável Indomável] },
    "sagacity" => { name: "Sagacidade", page: 48,
      description: "Facilidade para entender e interpretar informações, explicações ou situações, deduzir ou concluir resultados; agudeza de espírito; perspicácia, argúcia, astúcia.",
      levels: %w[Ingênua Razoável Astuta Brilhante Gênial] }
  }.freeze
end
