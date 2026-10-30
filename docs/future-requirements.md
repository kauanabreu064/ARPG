# Requisitos futuros revisados pelo usuário

Atualização de 29/10/2026. Os identificadores abaixo correspondem à lista recebida; **não indicam ordem de execução**. Todos estes recursos são futuros, salvo as bases já existentes descritas no panorama do projeto.

A aplicação deve apoiar a campanha e a mesa física. Não deve substituir automaticamente as rolagens, o sorteio de cartas e as decisões narrativas que o grupo quer realizar fora do site.

## F1 — Evento de Assimilação

- O mestre tem uma ação por jogador para iniciar a Assimilação quando o personagem a sofrer.
- A ação cria um evento na ficha daquele personagem.
- O evento informa quantos dados devem ser rolados, calculando essa quantidade pelas regras do livro.
- O jogador registra no evento os resultados das rolagens.
- O sorteio da carta ocorre fisicamente, fora do site; o jogador informa qual carta saiu.
- O jogador gasta os pontos resultantes para adquirir mutações, com os custos e condições previstos no livro.
- Pontos de mutação/Assimilação não devem ser confundidos automaticamente com XP.
- A implementação deve preservar o registro do evento e das escolhas realizadas.

Entrega local: mestre inicia evento inicial ou avanço; jogador registra resultados originais, modificadores justificados, cartas físicas e compra mutações sem confirmação adicional. Catálogo de 52 cartas/273 mutações, custos A/B/C e requisitos de nível; aumentos numéricos permanentes aplicados e demais efeitos descritos. Sem repetição de mutações; todos os símbolos precisam ser gastos. Pressão 10 alerta sem bloquear; só C de Inoportunas permanecem após concluir. Cancelamento seguro antes de compras; histórico/restauração preservam orçamento e benefícios. Não há rolador nem sorteador digital.

## F2 — Acampamento coletivo e NPCs

- Todas as fichas devem oferecer uma aba de acampamento da própria campanha.
- O acampamento pertence à campanha, não a um personagem individual.
- Jogadores e mestre acessam a mesma ficha coletiva da base.
- A aba registra informações como segurança, comida, água, saúde e recursos.
- Haverá uma área de NPCs ligados ao acampamento, com informações como Saúde, satisfação e requisições em andamento.
- Jogadores devem poder registrar informações e gerenciar a base de forma simples.
- O recurso serve de apoio à mesa física, sem automatizar todo o processo de sobrevivência.

Entrega local: ficha coletiva com os seis atributos de Refúgio e reservas separadas por tipo, expressas em níveis. Jogadores editam reservas/anotações; mestre edita atributos, NPCs e requisições. Base sem Saúde própria; NPCs têm Saúde atual/máxima numérica e satisfação livre. Requisições abertas/concluídas/canceladas, controladas pelo mestre. Histórico coletivo com estados antes/depois e proteção de formulários desatualizados. Consumo, produção, crises, excedentes e efeitos continuam resolvidos na mesa. Fotos, construções e demais extensões ficam para etapas posteriores.

## F3 — Catálogo e equipamentos personalizados

- Ampliar a lista de itens que podem ser adicionados ao jogo.
- Permitir que o jogador proponha seu próprio equipamento.
- O equipamento personalizado depende de aprovação do mestre.
- O fluxo deve distinguir proposta pendente de item aprovado e disponível na campanha.

Bases existentes: pacotes iniciais, catálogo limitado de extras comuns, artefatos prontos, Escassez e autorização do mestre.

Decisões recebidas: modelos restritos à campanha, com nome, tipo, descrição, Escassez, Qualidade e efeitos em texto livre. Aprovação disponibiliza no catálogo e concede uma unidade ao solicitante. Alterações exigem nova proposta e preservam os exemplares existentes.

Entrega local de F3: inventário operacional com itens iniciais separados, seleção de armas do Combatente, adição pelos catálogos atuais e edição direta por jogador/mestre. Quantidade, anotações e Qualidade (0–6) integram o histórico e a restauração. Busca por nome e tipo e propostas de equipamentos personalizados também foram implementadas localmente. Transferências e ampliação dos itens prontos seguem pendentes.

## F4 — Concessão e correção de XP pelo mestre

- O mestre seleciona os jogadores e informa a quantidade de XP que considera adequada para o momento.
- Pode conceder XP a vários jogadores em uma operação.
- Pode retirar XP quando precisar corrigir uma atribuição equivocada.
- O jogador investe o saldo pela loja na própria ficha, melhorando Conhecimentos e Práticas ou adquirindo Características.
- Não há moeda intermediária: “transformar em pontos” significa gastar XP para melhorar as Práticas.

Regra definida pelo usuário: quando o XP já foi gasto, é necessário desfazer os investimentos antes da retirada. Não gerar saldo negativo nem desfazer compras automaticamente.

Situação local: concessão e retirada em lote, loja na própria ficha, autorização de Características e estorno de compras da campanha estão implementados. Custos, saldo e requisitos são validados em transação. A restauração reconcilia as compras sem devolver XP duas vezes. Instintos continuam fora da loja de XP e precisam de um fluxo próprio; acabamento visual fica para o bloco H.

## F5 — Histórico da ficha e restauração aprovada

- A ficha tem um histórico das alterações realizadas durante a campanha.
- Cada entrada mostra a mudança de forma legível, por exemplo: “−5 de Saúde (20 → 15)”.
- Cada mudança fica vinculada ao estado completo da ficha imediatamente antes dela, disponível para consulta.
- Ao abrir a entrada “−5 de Saúde”, o jogador pode visualizar como estava toda a ficha antes do dano, não apenas o valor anterior da Saúde.
- A partir dessa entrada, o jogador pode solicitar a restauração daquele estado completo anterior. Não se trata apenas de somar 5 à Saúde atual.
- Exemplo: a ficha tinha Saúde 20 e XP 7; após perder 5 de Saúde e, mais tarde, gastar XP, restaurar o estado anterior ao dano aponta para a ficha com Saúde 20 e XP 7, incluindo os demais dados daquela versão. A decisão depende do mestre e o tratamento dos vínculos externos ainda deve ser definido.
- O mestre recebe a solicitação e aprova ou rejeita.
- A restauração não pode ocorrer apenas por ação do jogador.
- Devem ser preservados tanto o histórico anterior quanto a decisão do mestre e a restauração efetivada.

Decisões posteriores do usuário:
- Se a ficha mudar após o pedido, mostrar as mudanças ao mestre e permitir que confirme a restauração mesmo assim.
- Restaurar os dados individuais e preservar os dados coletivos atuais.
- Se houver nova mudança enquanto o mestre estiver analisando a tela, atualizar a análise e pedir confirmação novamente, sem exigir novo pedido do jogador.

Situação local: registro, consulta, pedidos e decisão do mestre estão implementados. Pedidos e decisões só são permitidos com a campanha em andamento; a consulta continua disponível depois do encerramento. Efeitos sobre futuras transferências de itens e outros vínculos ainda serão tratados quando esses sistemas existirem.

## F6 — Escudo digital do mestre

- Oferecer algumas regras do livro para consulta rápida na área do mestre.
- Funcionar como um escudo mais prático para apoiar a condução da sessão.
- Organização e acesso rápido têm prioridade sobre reprodução do livro inteiro.

Antes de implementar: selecionar quais regras são prioritárias e definir formato, busca, referências de página e apresentação de tabelas/resumos. Não pressupor quais regras o mestre quer consultar primeiro.

## F7 — Fotos e identidade da mesa

- Jogadores podem colocar foto de perfil.
- Na aba de acampamento, aparecem as fotos dos outros jogadores da mesma mesa.
- A apresentação deve dar identidade e maior imersão à campanha.

Antes de implementar: definir se foto de conta e retrato de personagem são o mesmo recurso, limites de upload, recorte e visibilidade. A galeria da campanha não pode expor contas de outras mesas.

## F8 — Entrada de jogadores depois do início — implementado localmente

- O mestre pode gerar convites durante a campanha; campanhas encerradas recusam novos convites e aceitações.
- O jogador mantém todas as escolhas individuais e dispensa proposta e adesão coletivas iniciais.
- Participa somente de ciclos abertos após concluir a ficha; ciclos já abertos e preparação dos antigos participantes são preservados.
- O mestre configura XP adicional e equipamentos especiais antes da conclusão. Os 7 XP normais continuam sendo o orçamento da criação; os adicionais ficam disponíveis na loja depois.
- Equipamentos especiais complementam o pacote e os extras normais. Podem vir do catálogo ou ser definidos pelo mestre para aquele jogador.
- A confirmação do mestre é obrigatória, inclusive com zero XP e lista vazia; alterações exigem nova confirmação.
- Conclusão, concessão única e histórico são atômicos. Depois da conclusão, mudanças usam os controles de XP e inventário. Restaurar o estado anterior à concessão não reabre a criação nem repete a entrega.

## F9 — Propósitos no mestre e novos eventos coletivos

- O mestre tem uma área com propósitos de cada jogador e propósitos da mesa.
- Quando um propósito da mesa é cumprido, deve ser possível iniciar um novo evento de propósitos.
- O novo evento repete a dinâmica de escolher uma proposta que não seja a própria.
- Não tratar os propósitos coletivos como uma etapa que só pode existir uma vez na vida da campanha.

Implementado conforme as decisões recebidas: mestre marca cumprimento e abre ciclo; todos propõem e jogadores aderem a uma proposta alheia. Cada confirmação soma novos propósitos aos anteriores não cumpridos. Cumpridos permanecem consultáveis e não entram na lista atual. Primeiro ciclo preservado, com histórico coletivo. Jogadores novos participam somente dos ciclos abertos após concluir sua ficha (F8).

## Direções já estabelecidas que continuam válidas

- Loja de XP acessada pelo indicador de experiência na própria ficha.
- Recursos atuais ajustados dinamicamente na própria ficha, substituindo a tela provisória separada.
- Criação por etapas será trabalhada junto com o visual.
- Identidade visual sombria e pós-colapso, inspirada em documento de campo, responsiva e simples de usar.
- Não inventar regras do RPG nem requisitos de produto onde a decisão ainda estiver em aberto.

## Entrega local de propósitos recorrentes [F9]

Mestre marca cumprimento e abre ciclo. Todos propõem e jogadores aderem a outra proposta. Cada confirmação soma os novos aos anteriores não cumpridos, mesmo para quem não teve propósito cumprido; os cumpridos permanecem consultáveis em histórico. Ativação por apoio de dois jogadores, propósito inerte e substituição seguem a dinâmica inicial. Primeiro ciclo preservado; novas rodadas e histórico próprios. Restauração individual mantém os coletivos atuais. Painel de propósitos pessoais disponível só ao mestre. Entrada tardia ainda depende das exceções de criação e da política de participação a definir.
