# ARPG

Aplicação Rails para organizar mesas de RPG, convidar jogadores e criar fichas
com Instintos, Conhecimentos, Práticas e propósitos pessoais.

## Ambiente

- Ruby 3.4.10 (`.ruby-version`) e Bundler.
- PostgreSQL e bibliotecas de desenvolvimento do cliente (`libpq-dev`).
- Node conforme `.node-version` e Yarn para compilar JavaScript com esbuild.
- Navegador moderno; testes de sistema usam Selenium.

## Desenvolvimento

Configure um usuário PostgreSQL com permissão para criar os bancos locais.
Por padrão, `config/database.yml` usa o usuário do sistema e os bancos
`arpg_development` e `arpg_test`. Credenciais podem ser fornecidas por
`DATABASE_URL`; não as adicione ao repositório.

```sh
bundle install
yarn install
bin/rails db:prepare
bin/dev
```

Crie uma conta pelo cadastro público (`/registration/new`, link “Criar minha conta”
no login). Os seeds não trazem usuários de exemplo; se preferir, crie um usuário
local pelo console, informando uma senha própria:

```sh
bin/rails console
```

```ruby
User.create!(email_address: "jogador@example.com", password: "uma-senha-local-forte", password_confirmation: "uma-senha-local-forte")
```

Após entrar, acesse `/campaigns`: quem cria uma campanha é seu mestre.
O mestre gera convites; cada convite permite a entrada de um jogador.
Os jogadores salvam e concluem suas fichas. A campanha pode ser iniciada
quando todos os jogadores tiverem concluído a criação e confirmado a adesão
a um propósito de outro participante. Todos, incluindo o mestre, precisam
enviar uma proposta antes de liberar as escolhas. Escolhas salvas como
rascunho não concluem a etapa.

## Verificação

Use um banco exclusivo para testes. Caso configure `DATABASE_URL`, confirme
que ela aponta para esse banco antes de preparar ou executar os testes.

```sh
yarn build
RAILS_ENV=test bin/rails db:prepare
bin/rails test
node --test test/javascript/*.test.mjs
bin/rails test:system
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit
```

Os testes de retrato precisam da `libvips` instalada (`apt-get install libvips`).
Os testes de sistema (`test/system`) abrem o Chrome sem janela pelo Selenium, que
baixa o navegador sozinho; no Linux/WSL ele precisa das bibliotecas `libnss3` e
`libasound2t64`. Eles cobrem login, a jornada mestre → convite → jogador → ficha
e regressões visuais (celular, recursos do mestre, algarismos).

Em checkout no Windows, o `.gitattributes` mantém `bin/`, `script/`, `Dockerfile`
e `Procfile*` com fim de linha LF; não converta esses arquivos para CRLF.

Regressões de convites:

```sh
bin/rails test test/models/campaign_invitation_test.rb test/controllers/campaign_invitations_controller_test.rb
```

## Estado do projeto

Consulte [o panorama atual](docs/project-overview.md) para funcionalidades, limitações e direções futuras.
[REVIEW.md](REVIEW.md) preserva a revisão inicial como registro histórico.
A configuração de produção ainda requer preparação antes de uma implantação.

## Ambiente local preparado neste checkout

As ferramentas deste computador estão instaladas em `.local-tools/`, fora do
versionamento. Para usá-las em um novo terminal:

```sh
source .local-tools/env
.local-tools/start-postgres
bin/dev
```

O PostgreSQL local usa a porta 55432 e um socket privado em `.local-tools/run`,
sem escutar conexões TCP. Os dados ficam em `.local-tools/pgdata`.

## Propósitos coletivos

Cada jogador com ficha concluída e o mestre enviam uma proposta. O envio
trava sua edição. Após todos enviarem, jogadores salvam e confirmam uma adesão
a uma proposta de outro participante da mesma campanha. A proposta própria
é mantida como o outro propósito do personagem. Apenas adesões confirmadas
contam para a ativação: são necessários dois jogadores, incluindo o autor
quando ele é jogador. Propostas sem esse apoio são exibidas como inertes.

Após todos confirmarem as adesões iniciais, durante a preparação da campanha,
o jogador pode substituir seu propósito próprio caso ele permaneça inerte.
A substituição é opcional, confirmada ao salvar e preserva a adesão inicial.
O novo propósito deve ser de outro participante da mesma campanha e diferente
da adesão já confirmada. A proposta original permanece no grupo, mas deixa
de contar com o apoio do autor. A tela de adesão mostra os dois propósitos
atuais e seus estados de ativação.

## Experiência inicial e aptidões

Durante o rascunho, a distribuição básica de Conhecimentos e Práticas soma
7 pontos, com máximo 2 por atributo. A seção de melhorias permite comprar
níveis adicionais com os mesmos 7 XP usados nas Características. Cada nível
custa o dobro do valor alcançado; todos os níveis intermediários são cobrados.
O saldo é recalculado ao salvar o rascunho, evitando cobrança duplicada.

Os aumentos ficam em `initial_aptitude_upgrades`, separados da distribuição
básica. Use `CharacterSheet#aptitude_value` para consultar o nível efetivo;
as colunas de aptidões mantêm a distribuição básica. O nível efetivo valida os
requisitos das Características e é exibido na consulta da ficha. A conclusão
bloqueia a edição de criação e preserva o saldo. Evolução durante a campanha
é um fluxo separado, ainda não implementado.

## Equipamentos iniciais

A criação permite escolher um dos nove pacotes básicos em
`config/initial_equipment_packages.json`. O rascunho pode ficar sem pacote,
mas a conclusão exige uma escolha válida. A consulta da ficha mostra os itens
do pacote e as posses básicas (vestuário, cantil e mochila).

A migration não atribui pacotes a fichas antigas: as já concluídas continuam
acessíveis e indicam quando não há pacote registrado. Os itens são uma lista
inicial de referência, sem controle de consumo ou movimentação de inventário.
O mestre pode permitir extras e definir o teto de Escassez durante a preparação.

### Equipamentos comuns extras

Se autorizados pelo mestre, jogadores podem escolher até três itens do catálogo
`config/common_equipment.json` no rascunho, respeitando o teto de Escassez.
Cópias repetidas ocupam escolhas separadas; nenhum XP é gasto em equipamentos.
O catálogo registra exemplos de equipamentos ordinários da página 94 do livro.
Itens comuns fora desse catálogo ainda não estão disponíveis.
Se a autorização ou o teto mudar, rascunhos devem ser corrigidos antes de salvar
ou concluir. Equipamentos de fichas concluídas permanecem como foram registrados.

### Artefato inicial

O jogador pode escolher um dos 18 artefatos prontos das páginas 96–97 do livro,
registrados em `config/initial_artifacts.json`, em vez dos equipamentos comuns
extras. A autorização do mestre continua obrigatória. Relíquia dispensa apenas
o teto de Escassez do artefato, sem liberar os itens comuns acima do teto.
A consulta da ficha mostra as características do artefato. Efeitos, munição,
cargas, dano e desgaste são administrados manualmente nesta versão; a montagem
de artefatos personalizados e a criação por etapas ficam para trabalhos futuros.

## Recursos durante a campanha

O jogador com ficha concluída pode acessar “Ajustar recursos atuais” enquanto
a campanha estiver em andamento. A edição permite Saúde, Determinação e
Assimilação atuais, com inteiros não negativos dentro dos máximos da ficha.
A experiência, os atributos, os níveis e os equipamentos não podem ser alterados
por esse formulário. Recuperar recursos até o máximo também é permitido.
A experiência permanece reservada ao mestre, que pode conceder e retirar XP
pela ferramenta de operações da campanha. Este fluxo registra valores manualmente,
sem executar automaticamente efeitos de dano, recuperação ou Assimilação.

## Direção das próximas interfaces

Consulte [as decisões de produto](docs/product-decisions.md) para a loja de XP
na ficha, os controles dinâmicos de recursos e a criação por etapas.

## Revisão dos planos futuros

- [Requisitos revisados pelo usuário](docs/future-requirements.md).
- [Plano de ação proposto para discussão](docs/action-plan.md).

Esses documentos descrevem trabalho futuro; não indicam recursos já implementados.

## Histórico da ficha — primeira entrega

Alterações bem-sucedidas dos recursos atuais geram uma entrada com autor, data,
diferenças e o estado completo anterior da ficha. A entrada e a alteração são
salvas na mesma transação. Salvar os mesmos valores ou falhar na validação não
cria entrada; se a gravação do histórico falhar, os recursos também não mudam.

O jogador acessa “Histórico da ficha” na consulta. O mestre acessa o histórico
dos personagens pela campanha. A listagem mostra até 50 entradas por página.
Abrir uma entrada exibe a ficha anterior em modo de consulta, com dados,
propósitos, Características, equipamentos e valores efetivos daquele momento.
Os dados de apresentação são preservados no JSON junto dos atributos e
associações individuais, com versão de formato para evolução futura.

O histórico começa com as alterações de recursos realizadas a partir desta
entrega. Não há reconstrução retroativa nem registro automático de todos os
outros fluxos. Solicitação e aprovação de restauração estão descritas abaixo.
A consulta histórica não restaura a ficha nem altera o estado coletivo da mesa.

### Solicitar e decidir restauração

Na versão histórica, o dono da ficha pode solicitar a restauração dos dados
individuais anteriores à mudança. O mestre encontra os pedidos pela campanha,
consulta as diferenças desde a solicitação e compara o estado atual com o alvo.
Pode aprovar mesmo que tenham ocorrido mudanças após o pedido, ou rejeitar.

Pedidos e decisões são permitidos somente durante campanhas em andamento.
Após o encerramento, versões e decisões permanecem consultáveis. Se houver
nova mudança enquanto a tela de análise estiver aberta, o mestre deve conferir
a análise atualizada e confirmar novamente, sem exigir novo pedido do jogador.

A aprovação restaura os atributos individuais e propósitos pessoais da versão,
incluindo XP e equipamentos. IDs, vínculo com a campanha e timestamps técnicos
não são revertidos. Propostas, adesões e demais dados coletivos atuais permanecem
como estão. A decisão e uma nova entrada de restauração são gravadas na mesma
transação dos dados; falhas não deixam restauração parcial. Pedidos já decididos
não são reaplicados. O jogador acompanha seu pedido, mas não pode aprová-lo.

Inventário com transferências e outros futuros sistemas ainda não existem;
seus conflitos e compensações precisam ser tratados quando forem implementados.

## Conceder e corrigir experiência durante a campanha

Na campanha em andamento, o mestre abre “Conceder ou corrigir XP”, seleciona
jogadores com ficha concluída e informa uma quantidade inteira positiva por
jogador. Cada operação é registrada e cria uma entrada no histórico de cada
ficha, com o estado anterior, o autor e a mudança do saldo.

A retirada não admite saldo negativo. Se algum jogador já gastou o XP e não
tem saldo suficiente, precisa desfazer investimentos antes; essa tela não desfaz
compras automaticamente. A loja permite estornar compras feitas durante a campanha.
Se algum alvo for inválido ou não puder receber a alteração,
a operação inteira é cancelada. As fichas são bloqueadas em ordem consistente
e o identificador da operação impede duplicação em reenvios do formulário.

Jogadores consultam as mudanças no próprio histórico, sem acesso à operação
em lote dos demais. O mestre consulta operações anteriores mesmo após o fim
da campanha, mas só cria operações durante a campanha em andamento.
O saldo é o valor atual da ficha: aprovações de restauração também podem
alterá-lo e permanecem registradas separadamente no histórico, sem reescrever
os registros das operações de XP que já ocorreram.

## Loja de experiência na ficha

Durante a campanha, o jogador abre a loja pelo indicador de XP na própria ficha.
Conhecimentos e Práticas evoluem um nível por compra, até 5, ao custo de duas
vezes o nível desejado. Instintos continuam fora da loja de XP; sua evolução por XP requer um fluxo próprio.
Para Características, o jogador solicita autorização, o mestre aprova ou rejeita
e o jogador confirma a compra. Aprovar não gasta XP. Estágio Avançado permanece
exclusivo da criação; requisitos e saldo são conferidos novamente na compra.

Somente compras feitas na loja podem ser estornadas. É necessário desfazer
níveis posteriores primeiro e preservar os requisitos das Características restantes.
Compras e estornos registram o estado completo no histórico. Restaurar uma ficha
reconcilia também as compras, sem devolver XP em duplicidade, inclusive para
versões anteriores à existência da loja. A apresentação visual será refinada depois.

## Inventário durante a campanha

O jogador abre “Inventário” pela própria ficha; o mestre acessa os inventários
pela campanha. Ambos podem adicionar equipamentos dos catálogos atuais, remover
itens e editar quantidade, anotações e Qualidade (0 a 6). Itens começam em
Padrão (3); desgaste, reparos, consumo e bônus continuam resolvidos na mesa.
Pacotes iniciais aparecem separados, sem duplicação ao salvar; o Combatente
escolhe suas duas armas entre as opções exibidas. A origem inicial é preservada.

Mudanças registram autor e estado anterior no histórico e podem ser restauradas
pelo fluxo de aprovação já existente, incluindo versões anteriores ao inventário.
Formulários desatualizados são bloqueados para preservar alterações posteriores.
Campanhas encerradas permitem consulta. A busca ignora acentos e permite filtrar
equipamentos comuns e artefatos. Transferências ficam para as próximas entregas.

## Propostas de equipamentos personalizados

Abra “Equipamentos personalizados e propostas” pela campanha ou pelo inventário.
O jogador envia nome, tipo comum/artefato, descrição, Escassez, Qualidade inicial
e efeitos em texto livre (obrigatórios para artefatos). O mestre revisa e aprova
ou rejeita. Uma aprovação adiciona uma unidade ao inventário do solicitante e
um modelo ao catálogo da campanha; reenvios não duplicam a entrega.

Os modelos aprovados são imutáveis. A opção de criar uma proposta baseada em
um modelo anterior copia os dados para nova análise, preservando os exemplares
existentes. O catálogo e as propostas respeitam os limites da campanha; propostas
pendentes de outro jogador ficam visíveis somente para o mestre. Restaurar uma
ficha preserva o catálogo coletivo e não repete a concessão automática.

## Acampamento coletivo e NPCs

A campanha e as fichas concluídas têm o link “Acampamento da campanha”. Todos
os participantes consultam a mesma base. Jogadores e mestre ajustam reservas
por tipo de recurso e anotações compartilhadas. Somente o mestre edita nome,
localização, População atual/capacidade, capacidade de Reservas, Mobilidade,
Defesa, Moral e Beligerância. Valores ainda não definidos ficam sem informação;
o total das Reservas é a soma dos níveis de recurso registrados.

O mestre cadastra e atualiza NPCs com Saúde atual e máxima, satisfação em texto
livre e anotações. Também registra as requisições e muda sua situação entre
aberta, concluída e cancelada. Jogadores consultam esses dados.

As mudanças exigem campanha em andamento e registram autor, data, estado anterior
e estado posterior no histórico coletivo. Formulários desatualizados são rejeitados.
O acampamento continua consultável depois do encerramento e não é revertido ao
restaurar uma ficha individual. Consumo, produção, crises, excedentes, desgaste
e efeitos continuam resolvidos na mesa. A base não possui Saúde própria.

## Assimilação assistida

Abra “Eventos de Assimilação” pela campanha ou pela ficha. O mestre inicia um
evento para um jogador com ficha concluída em campanha em andamento:

- Avanço: exige Determinação atual zero; aumenta Assimilação em um nível, reduz
  Determinação em um, preenche a nova reserva de Determinação e concede um ponto
  de Assimilação. O uso de Determinação antes de concluir continua sujeito à regra
  da mesa, exibida na tela; ajustes manuais de recursos permanecem disponíveis.
- Inicial: usa o nível inicial registrado, sem repetir o avanço de Estágio Avançado.
  Para fichas anteriores a este recurso, o primeiro evento registra o nível atual
  como referência inicial, sem tentar inferir avanços que não foram registrados.

O jogador rola fisicamente 1d10 + um d12 por nível do evento. Registra os símbolos
originais, modificadores resolvidos na mesa e justificativa quando houver ajuste.
O servidor valida o resultado original pela tabela dos dados e calcula os totais
finais; Clareza de Propósito anula os C após aplicar os modificadores.

No repouso, o jogador informa as cartas físicas: uma de Copas por A, uma de Ouros
por B e uma de Espadas por C. Paus somente entre as cartas disponibilizadas pelo
mestre ao iniciar o evento. Não há sorteio ou rolagem digital.

O catálogo contém 52 cartas e 273 mutações, com custos em A/B/C e requisitos de
nível. Compras não precisam de outra confirmação do mestre, não usam XP e não
podem repetir mutações já adquiridas. Todos os símbolos devem ser gastos para
concluir. Se as cartas não permitirem gastar o saldo, o mestre resolve na mesa.
Oito aumentos permanentes de +1 em aptidões e o aumento de Saúde por nível de
Vigoroso são aplicados automaticamente, inclusive acima do limite comum de 5;
ativações, penalidades e efeitos condicionais permanecem descritos para o jogo.
Aumento de capacidade de Saúde não cura dano atual automaticamente.

Durante um evento, a Pressão considera os C do teste. Ao concluir, só ficam
acumulados os C gastos em Inoportunas; C gastos em Singulares não permanecem.
Ao atingir 10, aparece o alerta de perda permanente de controle, conduzida pelo
mestre na mesa, sem bloqueio automático da ficha.

Resultados/cartas podem ser corrigidos antes da primeira compra. Cancelar exige
mestre e ausência de compras; o avanço só é revertido se os níveis ainda forem
os mesmos do evento. Alterações posteriores dos recursos são preservadas dentro
dos máximos restaurados. Histórico e restauração incluem eventos, saldos e
mutações, sem duplicar aquisições, aumentos ou estornos de XP.

## Propósitos recorrentes

Abra “Propósitos e novos ciclos” na campanha ou na ficha. O mestre consulta os
propósitos pessoais dos jogadores e os coletivos, registra o cumprimento de um
coletivo e abre o próximo ciclo. O primeiro ciclo continua nos registros originais.
O cumprimento não concede recursos automaticamente; Clareza de Propósito é
resolvida na mesa.

Todos os participantes elegíveis enviam uma proposta. Após todos os envios,
cada jogador confirma uma proposta de outro participante. A própria proposta
e a adesão entram na ficha imediatamente após essa confirmação, somando-se aos
propósitos anteriores não cumpridos. Propósitos cumpridos permanecem consultáveis
no painel e no histórico, mas saem da lista atual da ficha. Ativos e inertes ainda
não cumpridos continuam, portanto a quantidade de propósitos pode crescer.

O apoio de dois jogadores, incluindo o autor quando jogador, ativa a proposta.
O mestre não conta como apoiador da própria proposta. Depois de todas as adesões,
o jogador pode substituir seu próprio propósito inerte uma vez por outra proposta,
diferente da adesão já feita, antes de abrir o ciclo seguinte.

O mestre só abre outro ciclo após as adesões do atual terminarem e houver um novo
cumprimento. Reenvios não duplicam abertura nem cumprimento. Histórico registra
ator, data, propostas, adesões e substituições; falha no registro cancela a mudança.
Restaurar uma ficha individual preserva o estado coletivo atual. Somente campanhas
em andamento permitem mudanças; encerradas preservam consulta. Propósitos pessoais
de outros jogadores são exibidos apenas ao mestre.


## Entrada durante a campanha

O mestre pode gerar convites com a campanha em andamento. Em **Ajustes de entrada**,
configura e confirma XP adicional e equipamentos especiais, inclusive quando não houver
adicionais. O jogador preenche a ficha normal, mantendo os 7 XP iniciais; os benefícios
são entregues uma vez ao concluir e ficam registrados no histórico.
A preparação coletiva inicial é dispensada, e o novo jogador participa somente dos
ciclos abertos após concluir sua ficha. Campanhas encerradas não aceitam novas entradas.
