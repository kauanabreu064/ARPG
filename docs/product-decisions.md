# Decisões de produto

## Experiência durante a campanha

Direção definida pelo usuário em 29/10/2026:

- O mestre seleciona jogadores e concede a quantidade de XP que decidir.
- Também pode retirar XP para corrigir uma atribuição equivocada. Se o XP já foi gasto, é necessário desfazer investimentos antes de retirar; não criar saldo negativo nem desfazer compras automaticamente.
- O jogador clica no indicador de XP na própria ficha para abrir uma loja de investimentos.
- A loja oferece Conhecimentos, Práticas e Características. Instintos continuam fora da loja de XP; sua evolução por XP requer um fluxo próprio.
- “Transformar em pontos” significa gastar XP para melhorar Práticas; não representa uma moeda ou conversão adicional.
- Custos, requisitos e saldo devem ser validados no servidor ao efetuar um investimento.
- O jogador não pode conceder experiência a si mesmo.
- Conhecimentos e Práticas custam duas vezes o nível desejado, até nível 5, conforme o livro (p. 248).
- Características seguem solicitação do jogador, aprovação do mestre e confirmação da compra pelo jogador. A aprovação não gasta XP; requisitos são revalidados na compra. Estágio Avançado permanece exclusivo da criação.
- Somente compras feitas na loja durante a campanha podem ser estornadas. Desfazer níveis posteriores primeiro e preservar requisitos das Características restantes.
- Restaurações reconciliam o registro de compras com a versão restaurada, sem crédito adicional de XP.
- Esse fluxo de evolução durante a campanha é distinto do orçamento inicial de criação.

## Ajuste dinâmico dos recursos

- Futuramente Saúde, Determinação e Assimilação atuais serão ajustadas diretamente na ficha.
- O jogador não precisará abrir a tela pelo botão “Ajustar recursos atuais” a cada mudança.
- A tela atual é uma solução provisória, até implementar os controles dinâmicos.
- O formato dos controles, a confirmação de salvamento e o comportamento em caso de falha ainda serão definidos com o visual.
- Preservar as regras já autorizadas: somente a própria ficha concluída, em campanha em andamento, valores inteiros entre zero e o máximo, sem edição de experiência por esse fluxo.

## Criação por etapas

- Organizar a criação de personagem em etapas quando for trabalhado o visual.
- Manter a implementação funcional atual até essa etapa.

## Escopo

Estas são decisões para trabalho futuro. Este registro não autoriza inventar regras do RPG, implementar painel amplo do mestre ou alterar agora os fluxos de compra e edição.

## Revisão de requisitos de 29/10/2026

A lista completa das nove adições está em [Requisitos futuros](future-requirements.md).
Ela inclui Assimilação iniciada pelo mestre com registro de rolagens e carta física,
acampamento coletivo e NPCs, catálogo e aprovação de equipamentos, concessão/correção
de XP, histórico e restauração aprovada, escudo digital, fotos de perfil,
entrada tardia e novos eventos de propósitos.

A proposta de sequência e critérios de aceitação está no [plano de ação](action-plan.md).
As funcionalidades acima são futuras; a ordem original do usuário não é uma prioridade.

## Detalhamento do histórico da ficha

- Cada entrada exibe a mudança, como “−5 de Saúde (20 → 15)”.
- O jogador pode abrir essa entrada e consultar o estado completo da ficha imediatamente anterior à alteração.
- A solicitação de retorno aponta para essa versão completa; não é apenas a reversão isolada do campo alterado.
- O mestre aprova ou rejeita a restauração. Ela é registrada como uma nova mudança sem apagar o histórico.
- Mudanças posteriores ao pedido são mostradas ao mestre, que pode aprovar mesmo assim.
- A restauração preserva os dados coletivos atuais.
- Uma mudança ocorrida durante a análise exige conferir e confirmar a análise atualizada, sem exigir novo pedido do jogador.
- Pedidos e decisões de restauração só são permitidos enquanto a campanha estiver em andamento. Após o encerramento, histórico e decisões continuam consultáveis.
- Transferências de itens ainda não existem; seus efeitos serão definidos quando o inventário operacional for implementado.

## Inventário durante a campanha

Decisões recebidas em 29/10/2026 para o bloco C:

- Jogador gerencia diretamente o inventário da própria ficha; mestre gerencia os inventários dos jogadores da própria campanha.
- Pacotes iniciais aparecem separados em itens individuais, preservando a origem e sem duplicar equipamentos de fichas existentes.
- Transferências entre jogadores ficam para uma etapa posterior.
- Combatente mostra duas escolhas independentes de armas brancas do catálogo existente (faca, lança, facão, machado, espada e canivete), sem escolher pelo jogador.
- Quantidade, anotações e Qualidade são editáveis já nesta versão. Qualidade segue os níveis 0 a 6 do livro (p. 95), com Padrão (3) quando não informada pelo mestre.
- Desgaste, reparos, bônus e consumo continuam resolvidos na mesa, com registro manual dos resultados.
- A implementação local permite consultar, adicionar itens dos catálogos atuais, editar e remover; registra autor e estado anterior no histórico. O inventário integra a restauração, inclusive para versões anteriores ao recurso.
- Alterações só ocorrem durante a campanha em andamento. Depois, a consulta permanece disponível. Propostas de equipamentos personalizados foram implementadas em C3.

## Equipamentos personalizados

- Jogador com ficha concluída propõe nome, tipo, descrição, Escassez (0–6), Qualidade inicial (0–6) e efeitos. Artefatos exigem efeitos em descrição livre, revisados pelo mestre.
- Proposta pendente não concede item. Somente mestre da campanha aprova ou rejeita, com observação opcional; a decisão registra autoria e data.
- Ao aprovar, disponibilizar no catálogo da campanha e adicionar uma unidade ao inventário do solicitante, na mesma transação do histórico. Reenviar não concede outra unidade.
- Quantidade, anotações e Qualidade seguem os ajustes de inventário já autorizados. Os efeitos especiais continuam resolvidos fisicamente, sem automação.
- Para mudar a definição de um equipamento aprovado, criar nova proposta. Manter aprovação e exemplares antigos; modelos aprovados permanecem distintos e imutáveis.
- Catálogo aprovado é compartilhado apenas com a própria campanha. Jogadores veem suas propostas e os modelos aprovados; mestre vê todas as propostas da campanha.
- Restaurar a ficha pode remover um exemplar concedido, preservando o modelo aprovado no catálogo coletivo; reenviar a aprovação não concede outro exemplar. Adições manuais continuam seguindo as permissões do inventário.
- Propostas e decisões exigem campanha em andamento; consultas permanecem após o encerramento.

## Acampamento e NPCs

Decisões recebidas e implementadas localmente em 29/10/2026:

- Um acampamento por campanha, acessível pela campanha e pelas fichas; todos consultam os mesmos dados.
- Jogadores editam reservas e anotações compartilhadas. Mestre também pode fazer esses ajustes e é o único que edita atributos da base, NPCs e requisições.
- Base usa População atual/capacidade, Reservas atuais calculadas pelos recursos/capacidade, Mobilidade, Defesa, Moral e Beligerância, além de nome e localização.
- Reservas registram níveis separados de Água, Plantas, Animais, Madeira, Minerais, Biomassa, Alimento, Vestuário, Munição, Combustível, Medicamento e Material de Construção.
- Não atribuir valores de jogo sem definição da mesa: campos não informados permanecem vazios. Zero é um valor registrado, distinto de não informado.
- Base não tem Saúde própria. NPCs têm Saúde atual/máxima numérica, satisfação em texto livre e anotações. Saúde atual não pode superar a máxima informada.
- Mestre registra e altera requisições entre aberta, concluída e cancelada; jogadores consultam.
- Consumo, produção, crises e perdas não são automáticos. Excedentes são sinalizados sem descartar recursos ou alterar População.
- Histórico coletivo registra autoria, data e estados completos antes/depois. Falha no histórico cancela a alteração; formulário desatualizado não sobrescreve alterações de outro participante.
- Alterações somente em campanha em andamento; consulta permanece após encerramento. Restaurar ficha individual preserva o acampamento atual.
- Construções, crises, tragédias, automações e fotos da mesa ficam para definições e entregas posteriores.

## Assimilação assistida

Decisões recebidas em 29/10/2026 e implementadas localmente:

- Mestre inicia evento individual em campanha em andamento. Avanço aumenta Assimilação e reduz Determinação conforme a regra; exige Pontos de Determinação zerados. Novo nível de Determinação começa completo e concede o novo ponto de Assimilação (p. 59).
- Evento inicial separado não repete o avanço de Estágio Avançado. Nível inicial é guardado ao concluir criação; fichas antigas usam o nível no primeiro evento, sem inferir progressão anterior não registrada.
- Teste físico: 1d10 + um d12 por nível de Assimilação do evento (p. 124). Jogador registra resultado original, modificadores e justificativa; sistema calcula o total final. Sem justificativa, modificadores não são aceitos.
- Clareza de Propósito antes do fim da cena anula C do resultado. Cartas são registradas após o sorteio físico, com quantidades por A/B/C; Singulares são disponibilizadas pelo mestre.
- Jogador registra e compra sem confirmação adicional do mestre. Orçamento A/B/C separado de XP; custos e requisitos são validados no servidor, em transação.
- Não permitir repetição de mutações. Se cartas repetidas impedirem gastar todos os pontos, mestre resolve fisicamente; não criar compra ou conversão automática para contornar isso.
- Aplicar aumentos numéricos permanentes previstos: oito +1 em aptidões e o +1 de Saúde por nível de Vigoroso. Permitir ultrapassar o limite comum por mutação. Demais efeitos, ativações e penalidades permanecem descritos para resolução manual.
- Pressão: contar todos os C do teste durante o evento; depois de concluir, acumular somente C gastos em Inoportunas. C gastos em Singulares não permanecem acumulados.
- Pressão 10 exibe alerta; mestre conduz a perda de controle, sem bloquear automaticamente o jogador.
- Mestre pode cancelar antes de qualquer compra. Desfazer avanço somente se os níveis ainda corresponderem ao evento. Recursos que não mudaram voltam ao estado anterior; ajustes posteriores são preservados dentro dos máximos restaurados.
- Resultados/cartas podem ser corrigidos antes da primeira compra; depois disso usar restauração aprovada. Reenvios não duplicam evento ou aquisição.
- Histórico preserva eventos, orçamento, cartas, modificadores, mutações e aumentos. Restaurar reconcilia esses registros e os benefícios, incluindo versões antigas sem Assimilação.
- Investimentos de XP permanecem separados dos aumentos de mutação; uma mutação posterior não impede estornar o último nível de XP, respeitados os requisitos restantes.

## Propósitos recorrentes

Decisões recebidas e implementadas localmente em 29/10/2026:

- Mestre registra cumprimento e inicia o novo ciclo. Cumprimento de um propósito coletivo vale para todos os seus participantes; não gera ajustes automáticos de recursos.
- Preservar todos os propósitos anteriores não cumpridos, inclusive inertes. Os cumpridos permanecem em histórico/painel e deixam a lista atual da ficha.
- Todos propõem e todos os jogadores escolhem novamente, inclusive quem não teve propósito cumprido. Novos propósitos se somam aos não cumpridos; a quantidade por personagem pode aumentar.
- Novos propósitos passam a valer individualmente assim que o jogador confirma sua escolha, sem aguardar as demais adesões.
- Repetir as regras da preparação: cada jogador e mestre propõem um propósito; após todos enviarem, jogador escolhe proposta alheia; apoio de pelo menos dois jogadores, incluindo proponente quando jogador, ativa o propósito. Demais propostas ficam inertes.
- Após todas as adesões, permitir substituir uma vez o próprio propósito inerte por outra proposta, diferente da adesão confirmada, antes do próximo ciclo.
- Primeiro ciclo permanece nos registros originais; ciclos seguintes têm participantes, propostas e escolhas próprios. Não retornar a campanha à criação nem apagar adesões anteriores.
- Abertura exige novo cumprimento ainda não associado a um ciclo e conclusão das adesões do anterior. Participantes da rodada são fixados na abertura, incluindo mestre e jogadores com ficha concluída.
- Mestre consulta propósitos pessoais por jogador; demais jogadores não veem os pessoais alheios. Propostas de ciclo só são exibidas aos demais após a fase de envio; mestre e autor consultam os próprios registros enviados.
- Histórico coletivo registra autoria, data e conteúdo das mudanças. Falha no histórico cancela cumprimento, abertura, proposta ou adesão. Reenvios de abertura/cumprimento não duplicam ações.
- Restauração individual mantém ciclos, cumprimentos e escolhas coletivas atuais; snapshots guardam os propósitos que estavam na ficha e a participação nos ciclos naquela versão.
- Alterações somente em campanha em andamento; encerramento preserva consulta.
- Entrada de novos jogadores após o início permanece para a próxima entrega, com exceções de preparação a definir.

## Entrada durante a campanha — 30/10/2026

- O mestre pode gerar convites durante a campanha; campanhas encerradas recusam novos convites e aceitações.
- O jogador mantém todas as escolhas individuais e dispensa proposta e adesão coletivas iniciais.
- Participa somente de ciclos abertos após concluir a ficha; ciclos já abertos e preparação dos antigos participantes são preservados.
- O mestre configura XP adicional e equipamentos especiais antes da conclusão. Os 7 XP normais continuam sendo o orçamento da criação; os adicionais ficam disponíveis na loja depois.
- Equipamentos especiais complementam o pacote e os extras normais. Podem vir do catálogo ou ser definidos pelo mestre para aquele jogador.
- A confirmação do mestre é obrigatória, inclusive com zero XP e lista vazia; alterações exigem nova confirmação.
- Conclusão, concessão única e histórico são atômicos. Depois da conclusão, mudanças usam os controles de XP e inventário. Restaurar o estado anterior à concessão não reabre a criação nem repete a entrega.

## Criação em etapas e visual — 30/10/2026

- Direção escolhida: pós-apocalíptico discreto, escuro e legível, com detalhes de desgaste.
- Salvamento automático enquanto preenche, com retorno de salvando, salvo ou falha.
- Primeira versão mantém validações no servidor e impede que uma aba sobrescreva um rascunho alterado em outra.

### Sequência inicial da ficha

- Identidade → propósitos pessoais → Instintos, com transição suave e respeito à preferência de reduzir movimentos.
- Instintos em grade de três colunas, inspirada na página 44: cinco marcadores, com níveis 4 e 5 indisponíveis na criação.
- Descrições introdutórias transcritas das páginas 45–48, acessíveis por mouse, teclado e toque.

## Referência visual do Figma — 30/10/2026

- Page 1 corresponde ao login; Page 2 à listagem de mesas após autenticação.
- Aplicada primeira versão local da composição escura, títulos com serifa, login em duas colunas e cartões de mesas com busca e filtros por papel.
- Imagens originais ainda não importadas. Cadastro público, agenda de sessões e capas de campanhas exigem definições próprias; não foram simulados com dados fictícios.

### Conhecimentos e Práticas na criação

- Mesmo padrão visual dos Instintos, com marcadores, degradê por distância, saldo animado e cards de referência do livro.
- As duas etapas compartilham o orçamento básico de 7 pontos; cada aptidão permite 0 a 2 na distribuição inicial. Clicar novamente no nível selecionado retorna a zero. Melhorias com XP seguem na etapa de investimentos.

## Ajustes diretos por efeitos de cartas — 02/11/2026

- Jogador ajusta Instintos, Conhecimentos e Práticas da própria ficha; mestre ajusta as fichas da campanha.
- Disponível em fichas concluídas durante campanha em andamento. O usuário informa o valor final e um motivo; a alteração não gasta XP e permanece até ajuste manual posterior.
- Ajustes ficam separados da distribuição inicial, compras de XP e bônus automáticos, evitando reaplicar o bônus da carta. Integram o histórico, a consulta de versões e a restauração aprovada.
- Mantêm os limites de aptidões existentes (Instintos a partir de 1, demais a partir de 0; máximo 5 mais aumentos automáticos de mutações). Potência e Resolução recalculam Saúde máxima e limitam a Saúde atual ao novo máximo quando necessário, com ganho de Saúde atual proporcional ao aumento de Potência.
- Todas as exibições de cartas usam a mesma animação, inclusive consulta do mestre e mutações adquiridas em evento concluído.

## Ajustes de inventário e criação — 04/11/2026

- Flechas idênticas de pacotes iniciais ficam em uma única pilha com a quantidade total. Inventários legados são conciliados sem juntar exemplares com Qualidade ou anotações diferentes. Livros e armas a escolher continuam individuais.
- Estágio Avançado está sempre autorizado na criação, inclusive para entradas tardias. O avanço de níveis ocorre uma única vez ao concluir a ficha. A condução das Assimilações adicionais permanece na mesa; a Característica continua exclusiva da criação.
- Os símbolos de resultado são apresentados como Sucesso, Adaptação e Pressão nas descrições e registros. Os códigos internos dos dados e os valores das cartas do baralho permanecem os mesmos.
- Ganhos de Potência por ajuste manual ou bônus de mutação adicionam 6 de Saúde atual e máxima por ponto, preservando o dano já sofrido. Reenvios não concedem Saúde novamente. Reduções continuam limitando a Saúde atual ao máximo.
