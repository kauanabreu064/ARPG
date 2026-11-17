# ARPG — panorama para revisão do projeto

Data: 29/10/2026.

**Revisão dos planos futuros:** a nova lista do usuário foi consolidada em
[Requisitos futuros](future-requirements.md), com uma proposta por dependências
em [Plano de ação](action-plan.md). Esses documentos atualizam as seções de
planos e decisões abertas abaixo, sem alterar o estado funcional descrito.
 Documento preparado para o usuário corrigir o estado atual e atualizar os planos futuros. Não é um plano de ação fechado: prioridades, escopo e sequência serão definidos depois dessa revisão.

## 1. Objetivo e estágio atual

Aplicação web para gerenciar campanhas e fichas de personagens do RPG Assimilação. O foco atual é completar os fluxos funcionais; a identidade visual e a criação por etapas foram reservadas para depois.

Hoje existe um fluxo que começa na criação da campanha, passa por convites, ficha e preparação coletiva, e chega ao início da campanha e à atualização manual dos recursos do jogador. Ainda não é uma aplicação pronta para produção nem uma automação completa das regras do RPG.

## 2. Stack e execução

- Ruby 3.4.10 e Rails 8.1.x.
- PostgreSQL.
- ERB, assets com Propshaft e JavaScript com esbuild.
- Gems de Hotwire disponíveis; as interações atuais ainda são majoritariamente formulários e páginas tradicionais.
- Autenticação baseada em sessões do Rails.
- Minitest para testes; RuboCop para estilo; Brakeman e bundler-audit para segurança.
- GitHub Actions com jobs de testes, testes de sistema, lint e segurança.
- Dockerfile existente; produção ainda precisa de configuração e validação específicas.
- Ambiente local preparado em `.local-tools/`, ignorado pelo Git. Contas, senhas, ferramentas e dados locais não fazem parte do repositório.

## 3. Arquitetura e permissões

### Conta e participação

`User` representa a conta global. Não possui papel global de mestre ou jogador.

`CampaignMembership` liga uma conta a uma campanha e guarda seu papel: `master` ou `player`. Um usuário pode ser mestre em uma mesa e jogador em outra. Existe validação e índice único para impedir participação duplicada na mesma campanha.

`CharacterSheet` pertence à participação na campanha, e não diretamente à conta. Há índice único para uma ficha por participação.

### Organização das regras

- Models e concerns: validações, custos, requisitos e regras de negócio.
- Controllers: autorização, escopo da campanha, parâmetros e fluxo das requisições.
- Views: formulários e apresentação.
- Catálogos em JSON: Características, pacotes, equipamentos comuns e artefatos iniciais.

As rotas do jogador procuram sua própria participação na campanha. A rota de consulta da ficha não libera ao mestre um painel das fichas de todos os jogadores; esse produto ainda será definido.

## 4. Contas, autenticação e convites

Implementado:

- Login e encerramento de sessão.
- Fluxo de recuperação de senha com tokens; envio real em produção ainda requer configuração do mailer.
- Retorno ao endereço solicitado depois de autenticar.
- Criação da campanha com participação do criador como mestre, dentro de uma transação.
- Listagem e consulta das campanhas das quais a conta participa.
- Convite gerado apenas pelo mestre, com `signed_id`.
- Entrada como jogador ao aceitar o convite.
- Convite marcado com `used_at` e impedido de ser reutilizado.
- Consumo do convite e criação da participação na mesma transação, com bloqueio da linha do convite.

Limitações:

- O cadastro público existe (`/registration/new`); não há seeds permanentes de usuários de demonstração.
- Convites e entrada tardia estão implementados; remoção de participantes e outras mudanças de composição não fazem parte desta entrega.
- Testes de instância desatualizada do convite não substituem uma bateria de concorrência real.

## 5. Campanhas

Estados existentes: `character_creation`, `in_progress` e `finished`.

Implementado:

- A campanha começa em preparação/criação.
- Somente o mestre pode iniciar.
- É necessário haver jogador, fichas concluídas, propostas coletivas enviadas e adesões dos jogadores confirmadas.
- A campanha não pode ser iniciada novamente depois de sair da preparação.

Ainda falta:

- Definir e implementar o fluxo de encerramento; o estado `finished` existe, mas não há interface completa para finalizar.
- Definir alterações permitidas na campanha durante e depois das sessões.
- Definir o acompanhamento de personagens pelo mestre.

## 6. Criação da ficha

### Fluxo atual

Um formulário único permite salvar rascunho e concluir a criação. Valores digitados e mensagens de validação são mantidos quando há erro, com resposta HTTP 422.

Após concluir, a edição pelo formulário de criação é bloqueada. A ficha passa a ter uma tela própria de consulta. A criação em etapas é uma decisão futura associada ao trabalho de visual.

### Dados básicos

Nome, idade, geração, evento significativo e ocupação. As gerações são Pré-Colapso, Colapso e Pós-Colapso. Os dados obrigatórios são exigidos na conclusão.

### Instintos

Influência, Percepção, Potência, Reação, Resolução e Sagacidade.

- Faixa permanente de 1 a 5.
- Durante a criação, máximo 3 por Instinto.
- Na conclusão, soma igual a 9.
- Rascunho pode ter soma incompleta.

### Conhecimentos e Práticas

Conhecimentos: Biologia, Erudição, Engenharia, Geografia, Medicina e Segurança.

Práticas: Armas, Atletismo, Expressão, Furtividade, Manufatura e Sobrevivência.

- Distribuição básica entre os dois grupos soma 7 pontos na conclusão.
- Valor básico de 0 a 2 durante a criação.
- Melhorias compradas com experiência ficam separadas dessa distribuição.
- Nível efetivo considera a base mais os aumentos e não pode superar 5.
- Requisitos de Características e consulta da ficha usam os valores efetivos.

### Cabo de Guerra e Saúde

- Níveis de Determinação e Assimilação somam 10.
- Defaults atuais: 9 e 1.
- Pontos atuais são distintos dos níveis.
- Saúde por nível: `1 + Potência + Resolução`.
- Saúde máxima: seis vezes esse valor.
- Na conclusão, os recursos atuais são inicializados com seus máximos.
- O estado de Saúde é calculado pela quantidade atual de pontos.
- Não existe campo de Saúde temporária no estado final atual; ele foi removido a pedido do usuário.

## 7. Experiência inicial e Características

Implementado:

- Catálogo das 49 Características com nomes, custos e requisitos.
- Seleção no rascunho e apresentação na ficha concluída.
- Orçamento inicial de 7 XP compartilhado entre Características e melhorias de Conhecimentos/Práticas.
- Requisitos que combinam condições ou aceitam alternativas.
- Escolha obrigatória de um sentido para Sentido Aguçado.
- Bloqueio de Características desconhecidas, repetidas, sem requisitos ou acima do orçamento.
- Salvar novamente não cobra o mesmo investimento duas vezes.
- Desfazer escolhas no rascunho recompõe o saldo correspondente.

### Melhorias com XP

Cada nível comprado custa duas vezes o nível alcançado, incluindo todos os intermediários. Exemplo: 2 para 3 custa 6 XP; 0 para 2 custa 2 + 4 = 6 XP.

A persistência separa a distribuição básica dos aumentos, em `initial_aptitude_upgrades`. Para consultar o nível efetivo, o código usa `CharacterSheet#aptitude_value`; ler apenas a coluna básica não inclui as melhorias.

### Estágio Avançado

- O jogador seleciona no rascunho.
- O mestre da campanha aprova durante a preparação.
- O jogador não pode forjar essa aprovação pelo formulário.
- Sem aprovação, a conclusão é bloqueada.
- Ao concluir, aumenta Assimilação em 1 e reduz Determinação em 1, uma única vez.
- Evento inicial registra as rolagens/cartas físicas e compras de mutações sem repetir o avanço já aplicado.

Limitações:

- Os efeitos de todas as Características em testes, combate e narrativa não são automatizados.
- Não há fluxo completo de evolução durante a campanha.
- A aprovação específica de Estágio Avançado existe; isso não equivale a um painel geral do mestre.

## 8. Propósitos pessoais e coletivos

### Pessoais

- Pertencem à ficha e têm descrição obrigatória.
- É possível salvar rascunho com zero ou um.
- A conclusão exige exatamente dois.
- Os campos faltantes são reconstruídos ao abrir ou reapresentar o formulário.

### Coletivos

Propostas e escolhas pertencem à participação na campanha.

Fluxo implementado:

1. Cada jogador, depois de concluir a ficha, pode propor um propósito.
2. O mestre também propõe um, sem precisar de ficha de jogador.
3. Salvar rascunho e confirmar envio são ações separadas.
4. O envio bloqueia a edição da proposta.
5. Somente após todos enviarem as propostas é liberada a adesão.
6. Cada jogador escolhe uma proposta alheia da mesma campanha.
7. Salvar a escolha não confirma a adesão automaticamente.
8. A confirmação bloqueia a adesão inicial.
9. O personagem mantém sua proposta e a adesão escolhida como os dois propósitos.
10. A campanha só pode iniciar quando todos os jogadores tiverem confirmado.

Ativação e substituição:

- Um propósito precisa do apoio de pelo menos dois jogadores para ficar ativo.
- O autor conta se for jogador e tiver mantido sua proposta.
- A proposta do mestre precisa de adesões de dois jogadores.
- Propostas sem apoio suficiente são mostradas como inertes.
- Após todas as confirmações e ainda durante a preparação, o jogador pode substituir opcionalmente seu próprio propósito inerte por outra proposta da campanha.
- A substituição preserva a adesão inicial e impede duplicar o mesmo propósito.
- O autor deixa de contar como apoiador do propósito abandonado.
- Não há edição livre de adesões confirmadas nem fluxo geral de mudança desses propósitos durante a campanha.

## 9. Equipamentos iniciais e extras

### Pacotes

Nove pacotes básicos: Combatente, Curandeiro, Desbravador, Estudioso, Mercador, Nômade, Infiltrador, Selvagem e Sobrevivente.

- Escolha no rascunho.
- Pacote válido obrigatório para concluir novas fichas.
- Consulta dos itens no formulário e na ficha concluída.
- Vestuário, cantil e mochila são apresentados como posses básicas.
- Fichas concluídas antes desse recurso continuam acessíveis, sem receber pacote automaticamente.

### Autorização do mestre

- Extras começam desativados.
- Somente o mestre pode ativar/desativar e definir um teto de Escassez de 0 a 6.
- A configuração só pode ser alterada durante a preparação.
- Os jogadores podem consultar as regras, mas não alterá-las.

### Equipamentos comuns extras

- Até três itens do catálogo de exemplos do livro.
- Cada cópia ocupa uma escolha; cópias repetidas são contadas separadamente.
- Não gastam XP.
- Respeitam autorização e teto do mestre no servidor.
- Se as regras mudarem, rascunhos incompatíveis precisam ser corrigidos.
- A consulta de fichas concluídas preserva os equipamentos registrados.

### Artefato inicial

- Um dos 18 artefatos prontos, como alternativa aos extras comuns.
- Não é permitido combinar o artefato com os três itens comuns extras.
- Exige autorização do mestre e respeita a Escassez.
- Relíquia ignora o teto de Escassez do artefato, mas não libera extras sem autorização nem isenta os itens comuns do teto.
- Nome, Escassez e características do artefato aparecem na ficha.

Limitações:

- Os catálogos são listas iniciais, não um cadastro aberto de qualquer equipamento.
- Não há montagem de artefatos personalizados.
- Não há inventário operacional com movimentação, capacidade aplicada, consumo, munição, cargas, desgaste, reparos ou mudanças de Qualidade.
- Os equipamentos registrados são referências da ficha inicial, não um histórico completo das posses durante as sessões.

## 10. Consulta e recursos durante a campanha

### Consulta pelo jogador

A ficha concluída mostra identidade, os 18 atributos de aptidão, recursos atuais e máximos, estado de Saúde, experiência, Características, propósitos e equipamentos.

- Acesso apenas à própria ficha como jogador naquela campanha.
- Consulta disponível também durante preparação e depois do estado `finished`.
- Propósitos coletivos levam em conta a adesão confirmada e eventual substituição.
- Valores zerados e recursos não informados têm apresentação distinta.
- A consulta não altera a ficha.

### Ajuste dos recursos atuais

Implementado como formulário separado, acessado por “Ajustar recursos atuais”.

- Só para a própria ficha concluída em campanha `in_progress`.
- Permite Saúde, Determinação e Assimilação atuais.
- Permite reduzir ou recuperar até os máximos.
- Exige inteiros não negativos e impede ultrapassar os limites da ficha.
- Não permite alterar XP, atributos, níveis, equipamentos ou estado de criação por esse endpoint.
- O ajuste de recursos não automatiza consequências narrativas, dano ou recuperação; eventos de Assimilação têm fluxo separado.

A tela separada é provisória. A direção aprovada é ajustar diretamente na ficha com controles dinâmicos quando trabalharmos a interação e o visual.

### Histórico da ficha — primeira entrega local

- Alterações dos recursos atuais registram deltas, autoria e data.
- A entrada preserva os atributos e associações individuais da ficha antes da alteração, além de dados de apresentação e estados dos propósitos naquele momento.
- O dono da ficha e o mestre da campanha podem listar e consultar as versões.
- Registro e alteração são atômicos; validações sem sucesso e salvamentos sem mudança não criam versões.
- Não há versões retroativas nem integração automática de todos os outros fluxos.
- Pedidos de restauração e decisão do mestre estão implementados localmente, somente em campanhas em andamento.
- O mestre vê mudanças posteriores ao pedido e pode aprovar mesmo assim. Uma mudança durante a análise exige conferir a tela atualizada, sem abrir outro pedido.
- A restauração aplica os dados individuais e mantém os coletivos atuais. Cada aprovação cria uma nova entrada de histórico e preserva os registros anteriores.
- Rejeições ficam registradas sem alterar a ficha. Após o encerramento, o histórico e as decisões continuam consultáveis.

## 11. Validação e situação técnica

Última suíte local funcional: **303 testes, 2695 verificações, sem falhas, erros ou skips**. RuboCop e Brakeman passaram na validação local dessa etapa. Uma tentativa anterior de `test:system` ficou na descoberta do navegador pelo Selenium Manager. Não houve nova validação de navegador nesta entrega; os testes executados são de modelo e integração HTTP.

O CI usa PostgreSQL e executa testes, lint e segurança. A existência de um job `system-test` aprovado não significa, por si só, cobertura completa de todos os fluxos em navegador. O projeto ainda precisa ampliar os testes E2E e os testes de concorrência.

A confirmação do CI do commit desta entrega será informada no chat, após o envio. O código e esta documentação podem ser consultados no GitHub.

Outros pontos técnicos a revisar antes de produção:

- Mailer real, domínio, HTTPS, proteção por hosts e configuração de credenciais.
- Bancos e schemas dos adaptadores de cache, filas e cable conforme a estratégia de hospedagem.
- Build e execução do Dockerfile em ambiente limpo.
- Política de exclusão de campanhas/participações/fichas e suas associações.
- Dependências e manutenção do CI; o scanner exige uma versão atual do Brakeman.
- Revisão de concorrência, mudanças de composição da mesa e coerência entre preparação e início.
- O documento `REVIEW.md` é histórico da revisão inicial e contém pendências que podem ter sido resolvidas. Este panorama descreve o estado atual para revisão.

## 12. Direções futuras já definidas pelo usuário

Estas direções estão registradas também em `docs/product-decisions.md`.

### Loja de XP dentro da ficha

- O mestre disponibiliza XP ao jogador.
- O jogador clica no indicador de XP e abre uma loja de investimentos na própria ficha.
- A loja permite investir em melhorias de Conhecimentos e Práticas e aquisição de Características.
- “Transformar em pontos” significa gastar XP nessas melhorias, sem moeda adicional.
- Saldo, custos, requisitos e compras devem ser validados no servidor.
- O jogador não concede XP a si mesmo.
- Implementado localmente: concessão e retirada em lote; loja na ficha; solicitação, aprovação e confirmação de Características; estorno somente de compras da campanha. Conhecimentos e Práticas custam 2 × nível desejado, até 5. Instintos continuam fora da loja de XP; sua evolução por XP precisa de fluxo próprio. Restaurações reconciliam compras sem crédito duplicado; o visual será refinado no bloco H.
- Não confundir a evolução durante as sessões com o orçamento inicial de 7 XP.

### Recursos dinâmicos

- Substituir futuramente o botão/tela de ajuste por controles diretamente na ficha.
- Evitar navegação repetida para cada alteração.
- Definir salvamento, retorno de erro e comportamento de interação junto com o visual.
- Preservar as permissões e limites já definidos.

### Criação em etapas e identidade visual

- Organizar a criação em etapas quando for trabalhado o visual.
- Identidade sombria, pós-colapso, inspirada em ficha/documento de campo do universo de Assimilação.
- Interface moderna, responsiva e fácil de usar, sem aparência genérica de dashboard SaaS.
- Ideias anteriores incluem design system, tipografia, cores, cards, controles +/−, contadores, progresso, Cabo de Guerra e Saúde visuais.
- O desenho exato das etapas e componentes ainda não está fechado.

## 13. Áreas futuras que ainda exigem decisões

Sem prioridade ou ordem de execução definida neste documento:

- Evolução de Instintos integrada às Assimilações.
- Informações e ações do painel do mestre; não presumir acesso ou edição irrestritos.
- Ampliação das automações de efeitos de mutações, hoje com ativações e penalidades resolvidas na mesa.
- Ampliação dos itens prontos e transferências; inventário e propostas de equipamentos personalizados já estão implementados.
- Conclusão e arquivamento de campanhas.
- Cadastro/entrada de contas e operação em produção.
- Ajustes nas regras ou fluxos atuais que o usuário identificar nesta revisão.

## 14. Próxima etapa de implementação

A entrada tardia está implementada localmente (F3 do plano; F8 da lista original). A primeira versão do escudo digital foi implementada localmente com os tópicos escolhidos: testes, combate, dano e recuperação.

Depois seguem as pendências de catálogo, escudo digital e identidade visual conforme as definições recebidas. O acabamento visual inclui criação em etapas, recursos dinâmicos e fotos; não antecipar suas decisões de interação. Operação em produção exige configuração e validação próprias.

## Inventário operacional — entrega local

- Jogador gerencia a própria ficha; mestre gerencia as fichas de sua campanha.
- Pacotes são separados em itens e preservam origem; armas do Combatente recebem escolhas do catálogo.
- Quantidade, anotações e Qualidade 0–6 são editáveis. Qualidade inicial Padrão (3).
- Adição pelos catálogos comuns e de artefatos existentes; remoção direta, sem transferências.
- Histórico com autor e estado anterior, consulta histórica sem edição e restauração compatível com versões antigas.
- Edições exigem campanha em andamento; formulários desatualizados não sobrescrevem mudanças.
- Busca e filtro comum/artefato implementados. Ampliação dos itens prontos e efeitos automáticos permanecem pendentes.

## Equipamentos personalizados — entrega local

- Jogador propõe; mestre aprova/rejeita. Artefatos têm efeitos em descrição livre para revisão.
- Aprovação atômica: modelo no catálogo da campanha, uma unidade no inventário e entrada no histórico.
- Reenvios não duplicam propostas nem entregas. Modelos são isolados por campanha e imutáveis após o envio.
- Uma definição nova exige outra proposta e não altera exemplares existentes.
- Restauração individual preserva os modelos coletivos; aprovação não é repetida para compensar a restauração.
- Testes cobrem permissões, campos inválidos, reenvios, falha no histórico, isolamento entre campanhas e restauração.

## Acampamento coletivo e NPCs — entrega local

- Um registro por campanha, consultado por mestre/jogadores a partir da campanha e das fichas.
- Atributos de Refúgio configurados pelo mestre; reservas por tipo em níveis, com total calculado. Valores iniciais não são inventados.
- Reservas e anotações compartilhadas editáveis pelos participantes durante a campanha em andamento.
- NPCs com Saúde atual/máxima, satisfação livre e anotações; mestre gerencia esses dados e requisições abertas/concluídas/canceladas.
- Base sem Saúde própria. Produção, consumo, crises e excedentes continuam sob resolução física.
- Histórico coletivo com autor e estados antes/depois; alterações atômicas e proteção de formulários desatualizados.
- Encerramento preserva consulta. Restauração individual não modifica o acampamento coletivo.
- Fotos, construções e automações permanecem fora desta entrega.

## Eventos de Assimilação — entrega local

- Mestre inicia evento inicial ou avanço. Avanço exige Determinação zerada, ajusta níveis e reservas conforme o livro; inicial não repete Estágio Avançado.
- Jogador registra resultado físico original, modificadores e justificativa. Validação dos dados originais e cálculo dos totais finais no servidor; Clareza de Propósito anula Pressões.
- Cartas físicas por categoria, com Singulares autorizadas pelo mestre; sem sorteio digital.
- Catálogo com 52 cartas e 273 mutações, custos por símbolo e requisitos de nível; compras sem confirmação adicional e separadas do XP.
- Oito aumentos permanentes de aptidão e Vigoroso aplicados automaticamente; demais efeitos descritos para a mesa. Aumentar Saúde máxima não cura dano atual.
- Sem repetir mutações; se não houver compras possíveis para gastar tudo, mestre resolve na mesa.
- Pressão provisória inclui C dos eventos pendentes; ao concluir ficam somente C investidos em Inoportunas. Alerta ao atingir 10, sem bloqueio da ficha.
- Cancelamento pelo mestre antes da primeira compra; reversão dos níveis exige correspondência com o evento. Recursos posteriores preservados dentro dos máximos restaurados.
- Histórico completo de eventos, cartas, resultados, modificadores, gastos e mutações; restauração reconcilia o estado sem duplicar benefícios. Estorno de XP distingue aumentos da loja e aumentos de mutação.
- Testes incluem permissões, reenvios, requisitos, gastos mistos, cancelamento, efeitos numéricos, pressão, falha no histórico e compatibilidade de versões antigas.

## Propósitos recorrentes — entrega local

- Primeiro ciclo preservado na preparação; novas rodadas próprias, sem apagar propostas ou retornar a campanha à criação.
- Mestre registra cumprimento e abre próximo ciclo, mediante novo cumprimento e adesões anteriores concluídas.
- Todos os participantes elegíveis propõem; jogadores aderem à proposta de outro participante após o envio de todas.
- Novas escolhas passam a valer na confirmação de cada jogador e se somam aos propósitos anteriores não cumpridos; a quantidade pode crescer.
- Ativos/inertes por apoio de dois jogadores e substituição do próprio inerte após todas as adesões seguem a dinâmica inicial.
- Cumpridos saem da lista atual da ficha e ficam no painel/histórico com autor e data. Recursos/Clareza continuam resolvidos na mesa.
- Mestre consulta propósitos individuais dos jogadores; jogadores não têm acesso aos pessoais alheios.
- Histórico coletivo atômico, proteção contra duplicação de abertura/cumprimento e isolamento por campanha.
- Snapshots guardam propósitos e participação nos ciclos; restauração individual preserva escolhas coletivas atuais.
- Testes cobrem ativação imediata, retenção dos anteriores, apoio, papéis, privacidade, falha no histórico, encerramento e restauração.
- Entrada tardia (F3) implementada conforme as decisões de criação individual, adicionais do mestre e ciclos futuros.

## Entrada de jogadores durante a campanha — 30/10/2026

- O mestre pode gerar convites durante a campanha; campanhas encerradas recusam novos convites e aceitações.
- O jogador mantém todas as escolhas individuais e dispensa proposta e adesão coletivas iniciais.
- Participa somente de ciclos abertos após concluir a ficha; ciclos já abertos e preparação dos antigos participantes são preservados.
- O mestre configura XP adicional e equipamentos especiais antes da conclusão. Os 7 XP normais continuam sendo o orçamento da criação; os adicionais ficam disponíveis na loja depois.
- Equipamentos especiais complementam o pacote e os extras normais. Podem vir do catálogo ou ser definidos pelo mestre para aquele jogador.
- A confirmação do mestre é obrigatória, inclusive com zero XP e lista vazia; alterações exigem nova confirmação.
- Conclusão, concessão única e histórico são atômicos. Depois da conclusão, mudanças usam os controles de XP e inventário. Restaurar o estado anterior à concessão não reabre a criação nem repete a entrega.


## Interface e criação em etapas — 30/10/2026

- Login e diretório de mesas seguem as referências Page 1 e Page 2 do Figma: fontes locais licenciadas, paleta escura, filtros por papel, busca e ordenação.
- Criação centralizada, sem painel externo ou barra lateral, com bolinhas identificadas por tooltip e setas de navegação.
- Identidade e propósitos têm campos abertos e orientação narrativa.
- Instintos usam quadrados; Conhecimentos e Práticas usam losangos. Saldo restante animado, limites originais e cards de referência com destaque do nível atual.
- Cabo de Guerra ajusta os dois níveis juntos; fundo vermelho, azul e roxo responde ao equilíbrio.
- Salvamento automático serializado, proteção contra abas desatualizadas e token CSRF global para a transição de criação para atualização.
- Escudo do mestre: testes, conflitos, dano e recuperação, com referências de página.
- A imagem gerada para o login foi retirada por solicitação do usuário; o fundo permanece sem imagem.
