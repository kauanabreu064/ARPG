# Plano de ação — ARPG

Atualizado em 30/10/2026 após a entrada de jogadores durante a campanha. Este plano acompanha os requisitos de `future-requirements.md`, as decisões recebidas e as entregas verificadas. As etapas pendentes ainda exigem suas definições antes da implementação.

Nenhuma das funcionalidades futuras é implementada por este documento. Questões abertas são fechadas antes do incremento que depende delas; não é necessário resolver todas de uma vez.

## Situação consolidada

| Bloco | Situação |
| --- | --- |
| A — Histórico e restauração | Implementado |
| B — Concessão de XP e loja | Implementado; evolução de Instintos por XP permanece pendente |
| C — Inventário e equipamentos personalizados | Implementado; ampliar itens prontos e transferências permanece pendente |
| D — Acampamento e NPCs | Implementado; construções, fotos e automações não incluídas |
| E — Assimilação assistida | Implementado; ativações, penalidades e efeitos condicionais continuam na mesa |
| F1/F2 — Propósitos recorrentes | Implementado nesta entrega, com novos propósitos somados aos não cumpridos |
| F3 — Entrada após o início | Implementado localmente conforme as decisões de criação, adicionais e ciclos |
| G — Escudo digital | Primeira consulta implementada localmente: testes, combate, dano e recuperação |
| H — Visual, criação em etapas, recursos dinâmicos e fotos | Pendente das definições de interação e identidade |

Validação local mais recente: 297 testes e 2.646 verificações, sem falhas; RuboCop e Brakeman aprovados. Esta etapa ainda não foi enviada; o CI será conferido quando houver publicação. Publicação de código não significa implantação de um site em produção.

## Princípios e critérios comuns

- Entregas pequenas que possam ser testadas isoladamente.
- Models guardam regras e transições; controllers guardam autorização e escopo; views apresentam o fluxo.
- Todas as ações são limitadas à campanha e à participação autorizadas.
- Operações financeiras, compras, aprovações e restaurações devem ser transacionais e resistir a reenvio ou execução concorrente.
- Cada incremento inclui testes de regras e permissões e passa por `bin/rails test` e `bin/rubocop`.
- Verificar migrações em banco existente e instalação limpa quando houver mudanças de persistência.
- Adicionar testes de navegador para os novos fluxos principais; o job atual não representa cobertura completa de interação.
- Commits e push seguem autorização do usuário. Não incluir contas, senhas ou dados locais nos commits.

## Bloco A — Histórico e decisões do mestre [F5]

Por que vem cedo: XP, compras, Assimilações e equipamentos criarão mudanças que precisam de rastreabilidade. Isso reduz o retrabalho de adicionar histórico depois.

### Situação da primeira entrega local

Implementada a base para mudanças de recursos: gravação atômica, estado
completo anterior em JSON, resumo por recurso, autoria, data e consulta para
jogador e mestre. Versões históricas usam seus dados registrados e não
permitem edição. A2 permanece parcial: outros eventos ainda precisam ser
integrados. A3 (solicitar/aprovar restauração) foi implementado localmente, com pedidos e decisões restritos à campanha em andamento.

### A1. Definir o histórico

- Mapear todos os dados individuais e associações necessários para representar o estado completo da ficha; distinguir dados coletivos externos.
- Definir registro por ação significativa e informações mínimas de autoria e data.
- Decidir a representação de versões sem assumir que seja necessário reconstruir toda a arquitetura.

Aceite: exemplos de alterar recursos, conceder XP e comprar uma Característica têm estados e autoria definidos; nenhum exemplo altera outros jogadores por consequência.

### A2. Registrar e consultar mudanças

- Persistir o registro da mudança e o estado completo anterior da ficha na mesma transação da alteração.
- Exibir uma linha do tempo legível ao dono da ficha e ao mestre autorizado, com mudanças como “−5 de Saúde (20 → 15)”.
- Ao abrir uma mudança, permitir consultar a ficha completa no estado imediatamente anterior, identificada como versão histórica.
- Registrar alterações futuras de domínio sem depender apenas de callbacks genéricos.

Aceite: operações bem-sucedidas aparecem uma vez; falhas não produzem mudança de estado; uma conta não vê histórico de outra mesa. Uma entrada “−5 de Saúde” permite consultar o estado completo anterior, incluindo atributos, recursos, XP, Características e equipamentos daquele momento. A consulta histórica não altera a ficha atual.

### A3. Solicitar e aprovar restauração

- Jogador abre uma mudança, consulta o estado completo anterior e solicita a restauração dessa versão.
- A solicitação referencia a versão histórica persistida, sem aceitar um estado arbitrário enviado pelo navegador.
- Mestre consulta diferenças e aprova ou rejeita.
- Proteger contra aplicação repetida e contra estado desatualizado.

Escopo definido: restaurar o estado completo individual anterior à mudança, não apenas reverter o campo indicado. Mudanças posteriores ao pedido são apresentadas ao mestre, que pode confirmar mesmo assim. Dados coletivos atuais são preservados. Uma mudança após abrir a tela de análise exige conferir a tela atualizada, sem criar outro pedido. Conflitos envolvendo futuras transferências e sistemas externos serão tratados ao implementar esses recursos.

Aceite: rejeição não altera a ficha; aprovação restaura a versão individual solicitada e registra uma nova mudança, preservando o histórico. Se houve perda de 5 de Saúde e depois gasto de XP, a restauração anterior ao dano recupera também o XP e os demais dados daquela versão, conforme a política definida para conflitos externos.

## Bloco B — Concessão de XP e loja funcional [F4]

Depende do registro mínimo de A2. A3 pode ser entregue depois, se isso reduzir o primeiro incremento.

### B1. Conceder e retirar XP

- Mestre seleciona um ou mais jogadores da própria campanha.
- Informa quantidade e executa a concessão.
- Oferecer correção por retirada com registro de autoria.

Decisão recebida: exigir desfazer investimentos antes de retirar XP já gasto. Bloquear retiradas acima do saldo atual, sem dívida ou desfazimento automático.

Situação local de B1: concessão e retirada atômicas em lote, validação de permissões e saldo, deduplicação de reenvios e histórico por ficha implementados. O estorno de compras da campanha foi implementado em B2/B3.

Aceite: valores inválidos e participantes externos são rejeitados; o jogador não concede XP; reenvio não duplica a operação conforme a estratégia definida.

### B2. Investimentos durante a campanha — implementado localmente

- Conferir custos e limites de evolução no livro.
- Diferenciar níveis atuais durante o jogo da distribuição básica e dos aumentos da criação.
- Permitir investimentos em Conhecimentos, Práticas e Características acordadas.
- Validar saldo, requisitos e compra em uma transação.

Aceite: compra válida altera saldo e capacidade; compra inválida não altera nenhum dos dois; duas compras simultâneas não gastam o mesmo saldo.

### B3. Entrada da loja na ficha — implementado localmente

- Clicar no indicador de XP abre a interface de investimentos na própria ficha.
- Mostrar saldo, opções, custos, requisitos e resultado da compra.
- Começar por um fluxo funcional simples; acabamento visual entra no bloco H.

Aceite: o jogador consulta opções e investe sem editar XP diretamente; custo e saldo exibidos correspondem à regra do servidor.

Característica: jogador compra e envia pela loja da ficha; a aprovação do mestre conclui a compra, desconta XP e adiciona a Característica automaticamente. Saldo e requisitos são revalidados na aprovação; falhas mantêm o pedido pendente, sem gasto parcial. Não há uma segunda confirmação do jogador nem página de pedidos no seu fluxo. Somente compras da loja durante a campanha admitem estorno, respeitando níveis posteriores e requisitos. Instintos continuam fora da loja de XP; sua evolução por XP requer um fluxo próprio.

## Bloco C — Catálogo, posse e equipamentos personalizados [F3]

### C1. Definir item e inventário — implementado localmente

Decisões recebidas e implementadas: jogador e mestre gerenciam diretamente; pacotes separados em itens; duas escolhas de armas do catálogo para Combatente; quantidade, anotações e Qualidade editáveis. Transferências ficam para depois.

Inventário preserva a origem, não duplica pacotes ao editar, cria histórico e participa da restauração. Qualidade 0–6, padrão 3; efeitos e desgaste resolvidos na mesa.

- Distinguir definição do item, exemplar possuído, quantidade, Qualidade e origem inicial ou obtida em jogo.
- Decidir como pacotes e extras já registrados aparecem no inventário, preservando fichas existentes.
- Definir o primeiro escopo de gerenciamento, sem automatizar consumo ou capacidade por suposição.

Aceite: um exemplo de item comum e um de artefato têm representação consistente e migração sem duplicação.

### C2. Ampliar o catálogo e adicionar itens ao jogo — entrega parcial

- Busca por nome sem distinção de acentos, filtro comum/artefato e seleção dos catálogos atuais implementados; ampliação permanece pendente.
- Definir quem adiciona itens à campanha e à posse do personagem.
- Manter Escassez e regras de autorização aplicáveis.

Aceite: adicionar e remover/transferir itens segue a política definida e gera histórico quando afetar a ficha.

### C3. Propor e aprovar equipamento — implementado localmente

- Jogador cria proposta com os campos definidos.
- Mestre da campanha aprova ou rejeita.
- Registrar item disponível somente após a aprovação necessária.

Decisões recebidas e implementadas: nome, tipo comum/artefato, descrição, Escassez e Qualidade inicial; efeitos em texto livre, obrigatórios para artefatos. Mestre revisa e aprova/rejeita, com observação opcional. Aprovação adiciona uma unidade ao solicitante e um modelo imutável ao catálogo da campanha. Alterações posteriores exigem nova proposta e preservam exemplares anteriores.

Envio e aprovação resistem a reenvios. Aprovação, entrega e histórico ocorrem na mesma transação. Restaurar a ficha mantém a aprovação coletiva e não repete a entrega automática. Modelos não atravessam campanhas.

Aceite: proposta pendente não concede efeitos; mestre externo não aprova; alterações e decisões ficam registradas.

## Bloco D — Acampamento e NPCs [F2]

### D1. Ficha coletiva do acampamento — implementado localmente

- Criar registro pertencente à campanha.
- Abrir a mesma ficha coletiva a partir das fichas dos jogadores e da área do mestre.
- Implementar primeiro os campos acordados de base, segurança e recursos.

Decisões recebidas e implementadas: seis atributos de Refúgio; recursos separados em níveis; jogadores editam recursos/anotações; mestre edita atributos da base. Base sem Saúde própria. Histórico coletivo com estados antes/depois, autoria e proteção contra sobrescrita por formulários antigos. Consumo, produção e consequências resolvidos na mesa.

Aceite: todos os membros autorizados veem os mesmos dados; uma mesa não acessa o acampamento de outra; alterações não geram acampamentos individuais duplicados.

### D2. NPCs e requisições — implementado localmente

- Associar NPCs ao acampamento.
- Registrar os campos acordados, incluindo Saúde, satisfação e requisições.
- Mestre cadastra/edita NPCs, Saúde atual/máxima e satisfação livre; cria e atualiza requisições abertas/concluídas/canceladas. Jogadores consultam.

Aceite: informações persistem e respeitam permissões; não há consumo automático de recursos sem regra aprovada.

## Bloco E — Assimilação assistida [F1]

### E1. Regras e evento iniciado pelo mestre — implementado localmente

- Conferir no livro a quantidade de dados, resultados e pontos.
- Definir os estados do evento e as ações de mestre/jogador.
- Mestre inicia o evento para um personagem da campanha.

Aceite: evento aparece na ficha correta e informa os dados pela regra validada; jogador não inicia o evento como se fosse mestre.

### E2. Registrar rolagens e carta física — implementado localmente

- Campo para resultados das rolagens.
- Campo ou seleção para a carta sorteada fora do site.
- Validar formato, correções e quem confirma os registros.

Aceite: o site registra e orienta o procedimento sem sortear automaticamente a carta; resultados inválidos não liberam compras.

### E3. Gastar pontos em mutações — implementado localmente

- Catálogo e requisitos de mutações conforme o livro.
- Orçamento próprio do evento.
- Compra e conclusão com persistência transacional e histórico.

Aceite: pontos não se confundem com XP; não há gasto duplicado nem mutação sem requisito; encerramento preserva os resultados físicos informados.

Entrega local: evento inicial separado do avanço, sem repetir Estágio Avançado; resultados originais, modificadores e justificativa; cartas físicas; 52 cartas/273 mutações com orçamento A/B/C. Oito aumentos de aptidão e Vigoroso aplicados, demais efeitos descritos. Não repetir mutações; mestre resolve cartas sem compra viável. Pressão ao concluir acumula apenas gastos em Inoportunas; 10 exibe alerta sem bloqueio. Cancelamento seguro antes das compras e integração completa com histórico/restauração.

## Bloco F — Propósitos recorrentes e entrada tardia [F8, F9]

### F1. Definir ciclos de propósitos — implementado localmente

- Separar propósito ativo, inerte e cumprido.
- Preservar as propostas e escolhas atuais como primeiro ciclo.
- Definir regras de encerramento de um ciclo e abertura de outro.

Aceite: iniciar um novo ciclo não apaga a história nem altera silenciosamente as escolhas anteriores.

### F2. Área do mestre e novo evento — implementado localmente

- Mestre consulta propósitos individuais e da mesa conforme o escopo aprovado.
- Implementar o registro de cumprimento e o início de novo evento.
- Repetir proposição/adesão sem permitir escolher a própria proposta.

Decisões recebidas e implementadas: mestre marca cumprimento e abre ciclos; todos propõem e jogadores aderem a outra proposta, após todos os envios. Cada confirmação soma novos propósitos aos anteriores não cumpridos, inclusive para quem não perdeu propósito. Cumpridos ficam em histórico. Apoio de dois jogadores ativa; substituição do próprio inerte após adesões permanece disponível uma vez, antes do próximo ciclo.

Painel do mestre inclui propósitos pessoais por jogador e coletivos. Rodadas e histórico próprios, sem reabrir criação, com participantes fixados na abertura. Novo ciclo exige cumprimento ainda não renovado e adesões anteriores concluídas. Restauração individual preserva o estado coletivo atual.

Aceite: todas as etapas têm estados claros; uma campanha em andamento consegue repetir o fluxo sem retornar à criação inicial.

### F3. Entrada de jogador em campanha em andamento — implementado localmente

- O mestre pode gerar convites durante a campanha; campanhas encerradas recusam novos convites e aceitações.
- O jogador mantém todas as escolhas individuais e dispensa proposta e adesão coletivas iniciais.
- Participa somente de ciclos abertos após concluir a ficha; ciclos já abertos e preparação dos antigos participantes são preservados.
- O mestre configura XP adicional e equipamentos especiais antes da conclusão. Os 7 XP normais continuam sendo o orçamento da criação; os adicionais ficam disponíveis na loja depois.
- Equipamentos especiais complementam o pacote e os extras normais. Podem vir do catálogo ou ser definidos pelo mestre para aquele jogador.
- A confirmação do mestre é obrigatória, inclusive com zero XP e lista vazia; alterações exigem nova confirmação.
- Conclusão, concessão única e histórico são atômicos. Depois da conclusão, mudanças usam os controles de XP e inventário. Restaurar o estado anterior à concessão não reabre a criação nem repete a entrega.

Aceite verificado por testes: convite, permissões, confirmação obrigatória, limite inicial de XP, concessão única, histórico transacional, restauração e preservação da prontidão/ciclos existentes.

## Bloco G — Escudo digital [F6]

Primeira versão local implementada conforme a seleção do usuário: testes, combate, dano e recuperação. Acesso restrito ao mestre, navegação por tópicos e páginas impressas do livro. Validação: 2 testes de integração, 20 verificações; RuboCop aprovado.

- Selecionar os tópicos de consulta rápida.
- Organizar resumos/tabelas com referências de página.
- Implementar acesso prático na área do mestre, com busca ou navegação conforme o conteúdo.

Aceite: o mestre chega às regras selecionadas com poucos passos; resumos mantêm o significado do livro e não são confundidos com regras já automatizadas.

## Bloco H — Identidade visual, fotos e interação [F7 e decisões anteriores]

### H1. Estrutura visual e criação em etapas — primeira versão local

- Aplicado tema pós-apocalíptico discreto: escuro, legível e com desgaste sutil. Navegação geral entre áreas ainda pode ser aprimorada.
- Criação dividida em oito etapas, com salvamento automático, indicação de falhas e proteção contra sobrescrita entre abas. Campos inválidos permanecem na tela até correção; apenas salvamentos confirmados são persistidos.
- Preservar o acesso a personagens já concluídos e às campanhas existentes.

Aceite: retomar o rascunho mantém os dados; voltar entre etapas não perde investimentos; layout funciona em celular e computador.

### H2. Recursos dinâmicos e acabamento da loja

- Substituir o botão/tela provisória por controles de Saúde, Determinação e Assimilação na ficha.
- Definir salvamento, retorno visual, falha de rede e múltiplos cliques.
- Integrar a loja de XP ao mesmo padrão visual.

Aceite: limites e permissões continuam no servidor; falha não aparece como sucesso; experiência continua controlada pela concessão do mestre e pelo investimento autorizado.

### H3. Fotos e identidade da mesa

- Definir foto de conta versus retrato de personagem.
- Implementar upload, substituição e remoção.
- Mostrar participantes da campanha com suas fotos na aba de acampamento.

Aceite: somente o dono altera sua imagem; formatos/tamanhos seguem os limites definidos; fotos exibidas correspondem aos membros da mesa correta.

## Revisão final e publicação

Depois de consolidar os blocos e as prioridades:

- Testar uma campanha completa com mestre e jogadores, incluindo entrada tardia, gasto/correção de XP, histórico, Assimilação e novo ciclo de propósitos.
- Revisar cadastro, recuperação de conta, mailer, uploads e operação em produção.
- Validar build, migrações, backup e recuperação dos dados no ambiente escolhido.
- Publicar apenas quando o destino e os requisitos operacionais estiverem definidos pelo usuário.

## Próxima decisão recomendada

Histórico, XP, inventário e propostas de equipamentos estão implementados localmente. Acampamento e NPCs também foram implementados conforme as decisões recebidas. O bloco E também está implementado conforme as decisões recebidas. Os ciclos de propósitos (F1/F2) também estão implementados. F3 está implementado localmente. A primeira consulta do escudo digital (G) está implementada localmente com testes, combate, dano e recuperação. A etapa atual é H1: estrutura visual e criação em etapas; direção escura pós-apocalíptica e salvamento automático foram escolhidos e implementados na primeira versão local. A ampliação dos itens prontos do catálogo continua pendente de seleção.


## Revisão de entrega — 31/10/2026

- Ficha interativa: Saúde, Determinação e Assimilação atuais, consumo de itens, inventário e loja integrados; histórico e acampamento acessíveis dentro da ficha.
- Mesa do jogador reduzida às informações e ações essenciais. Novos ciclos e Assimilações apresentam avisos contextuais na ficha.
- Visual atualizado para ficha, histórico individual/coletivo, equipamentos e propostas, eventos de Assimilação, ciclos de propósitos, convites e recuperação de senha. Registro de cartas físicas por seleção visual, sem sorteio pelo site.
- Prévias disponíveis somente em desenvolvimento; não iniciam eventos nem alteram fichas. Compras de mutações na prévia são simulações locais.
- Recuperação de senha validada em testes, com textos e e-mail em português. Envio real ainda exige SMTP, remetente e domínio configurados.
- Validação desta entrega: 324 testes, 2.880 verificações, sem falhas; RuboCop sem infrações.

Pendências para as próximas entregas:

1. Concluído: lista/detalhe dos pedidos de restauração e listagem dos eventos de Assimilação personalizados; ficha histórica usa a apresentação atual com valores antigos e sem edição.
2. Próxima etapa: revisar o visual e os fluxos do mestre. Concluído para o jogador: acessos antigos de inventário e recursos redirecionam à ficha; controles de inventário do mestre preservados.
3. Permitir navegação de revisão pelas etapas de eventos reais de Assimilação antes das compras; hoje a navegação por bolinhas foi demonstrada nas prévias. Validar a experiência completa dos eventos e ciclos reais com os novos componentes.
4. Fotos de perfil/retratos e exibição no acampamento (H2); definir os detalhes antes de implementar.
5. Ampliar o catálogo de itens conforme seleção do usuário. Transferências entre jogadores permanecem para uma entrega posterior.
6. Configurar entrega real de e-mails e preparar publicação: domínio, remetente, servidor de envio, persistência dos trabalhos em segundo plano e demais ajustes do ambiente de produção.
7. Revisão em celulares, teclado e movimento reduzido; organizar os estilos acumulados após fechar o visual.


## Sincronização das telas — 02/11/2026

Implementada revisão persistente por campanha, incrementada após a confirmação de alterações nos dados ligados à mesa. Fichas, acampamento, NPCs/requisições, propósitos, eventos, XP, inventário e pedidos atualizam as telas abertas sem exigir F5. A listagem de mesas acompanha as campanhas do usuário.

As páginas verificam a revisão a cada 3 segundos enquanto estão visíveis e novamente ao retornar à aba. O servidor informa apenas a revisão; cada conteúdo continua passando pela autorização da sua própria rota. Não depende de Redis ou processos adicionais.

Campos em edição, alterações não salvas e operações em andamento adiam a atualização, com aviso discreto. Ao concluir o ajuste, a atualização pendente é aplicada. Rolagem e seções abertas são preservadas. Acampamento e histórico abertos dentro da ficha são atualizados no próprio painel, sem sair da aba.

Validação: testes de isolamento por campanha, revisões de fichas/propósitos/acampamento/NPCs, cancelamento transacional e endpoints; verificação no navegador de atualização automática e preservação de formulário preenchido. Suíte completa: 340 testes, 2.993 verificações, sem falhas.

### Fechamento visual e funcional — 02/11/2026

- Painel do mestre desde criação da mesa e convites até início da campanha, recursos dos personagens e aprovações com contadores.
- Inventário do mestre em lista expansível, catálogo em janela com busca instantânea e filtros, ajustes de quantidade, qualidade e anotações.
- Histórico de XP com operações, participantes e cores para concessões/retiradas; ajustes iniciais e entrada tardia no mesmo padrão visual.
- Retrato por personagem (sem foto de conta), editável pelo dono, exibido na ficha e nos habitantes do acampamento. Imagens autenticadas, normalizadas para WebP, até 5 MB e 24 megapixels na origem. Retratos são cosméticos e não integram restauração de estados mecânicos da ficha.
- Escudo ampliado com Adaptações, apoio, gastos de Determinação, Agir por Instinto e recuperação de pontos, conforme páginas 38–41 e 59–60.
- SMTP preparado por variáveis de ambiente; instruções em `docs/email-setup.md`. Entrega real depende de domínio/remetente, provedor e credenciais do responsável. Ainda não foi testada em caixa de e-mail real.
- Revisão responsiva encontrou e corrigiu o rodapé do catálogo cortado em celular e o título de Acampamento nos atalhos do mestre.
- Suíte completa: 344 testes, 3026 asserções, sem falhas. Verificações de estilo e segurança sem alertas. CI remoto será verificado após publicação.
- A primeira execução remota identificou alertas novos de Addressable 2.9.0. Atualizado para 2.9.2 e alterado `bin/bundler-audit` para atualizar a base de alertas por padrão antes da análise local.

### Preparação da hospedagem pessoal gratuita — 02/11/2026

- Banco ARPG provisionado na organização Kauan do Neon, região São Paulo e plano Free. Conexões locais em `.env.local`, fora do Git.
- Inicialização Render com migrations por conexão direta, atendimento por conexão pooled e configuração de banco único.
- Bootstrap opcional da primeira conta sem sobrescrever senhas existentes. HTTPS em produção e exclusão de ferramentas/segredos locais do contexto Docker.
- Flags para suspender recuperação por e-mail e envio de retratos enquanto os serviços persistentes não estiverem configurados. Desenvolvimento local preservado.
- Incluídos os refinamentos de escudo, nomes completos dos símbolos, retrato e histórico detalhado de XP revisados pelo usuário.
- Atualizadas Nokogiri, Loofah e rails-html-sanitizer após novos alertas de segurança. Testes do ambiente gratuito adicionados; publicação efetiva depende das variáveis secretas e da conta inicial no Render.

### Cadastro de jogadores e exclusão de mesas — 02/11/2026

- Cadastro público com e-mail normalizado, validação de duplicidade, tamanho e senha com confirmação. O login oferece “Criar minha conta”; após cadastro com convite, o jogador retorna ao convite para confirmar a entrada.
- Exclusão permanente disponível somente ao mestre no rodapé da mesa, exigindo o nome exato. Remove registros da campanha em transação, incluindo vínculos circulares de propósitos e restauração, preservando contas e outras campanhas.
- Participantes com a mesa aberta são redirecionados para Minhas mesas quando a sincronização identifica que ela foi removida.
- Validação: suíte completa com 357 testes passou antes da última checagem de limite de e-mail; testes específicos cobrem cadastro, convite, permissões, confirmação e relações cruzadas na exclusão. A versão será aplicada ao serviço Render pelo deploy automático.

### Proteção contra cliques repetidos — 02/11/2026

- Formulários bloqueiam novos envios enquanto a navegação está em andamento e exibem “Enviando…”, preservando a ação escolhida. Voltar pelo navegador restaura os controles.
- Mesas e convites usam identificadores de criação: repetir o mesmo pedido retorna o registro existente. A criação da mesa e do vínculo do mestre ocorre na mesma transação.
- Envios internos do acampamento também bloqueiam duplicações durante a requisição. Testes JavaScript passam a integrar o CI, além dos testes de repetição no servidor.

### Salvamento dos propósitos e estabilidade da loja — 02/11/2026

- Corrigida a associação dos IDs dos propósitos quando envios multipart convertem quebras de linha LF em CRLF. O servidor também recupera o vínculo de propósitos iguais enviados sem ID, sem duplicar os registros.
- Respostas de validação retornam a revisão persistida, permitindo corrigir e salvar novamente sem conflito artificial.
- Compras, pedidos e estornos da loja atualizam a própria ficha sem recarregar a página, preservando posição e altura dos cards. Pedidos pendentes continuam no mesmo lugar no catálogo.
- Saldo permanece visível durante a rolagem; botões se ajustam aos cards. Cartas de mutação recuperam elevação, ampliação e brilho também por foco/toque, preservando a preferência por movimentos reduzidos.


### Revisão geral — 02/11/2026

- Relatório consolidado em `docs/review-2026-11-02.md`, com escopo, evidências, correções e prioridades.
- Corrigidas validação de redefinição de senha, abrangência da flag de recuperação, início atômico da campanha, colisão de identificadores de criação e geração inválida no rascunho.
- Próximas prioridades técnicas: cenários reais de navegador (o job de sistema atual executa zero testes), procedimento de backup/restauração e redução das sobreposições de CSS/JavaScript.

### Cartas compartilhadas e ajustes de aptidões — 02/11/2026

- Galeria animada compartilhada entre jogador, mestre, evento e histórico. Evento concluído exibe as mutações adquiridas como cartas.
- Números de Instintos, Conhecimentos e Práticas abrem ajuste direto por efeito, para dono e mestre. Exige motivo e valor atual esperado, preserva XP e bônus/compras e registra a ficha anterior.
- Restauração de versões antigas sem o novo campo remove os ajustes posteriores corretamente. Histórico distingue aumentos/reduções e registra autoria e motivo.
