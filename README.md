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

A aplicação não possui cadastro público nem usuários de exemplo nos seeds.
Crie um usuário local pelo console, informando uma senha própria:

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
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit
```

Regressões de convites:

```sh
bin/rails test test/models/campaign_invitation_test.rb test/controllers/campaign_invitations_controller_test.rb
```

## Estado do projeto

Consulte [REVIEW.md](REVIEW.md) para os achados da revisão inicial e prioridades.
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
Equipamentos extras, artefatos e teto de Escassez serão configurados em outra etapa.
