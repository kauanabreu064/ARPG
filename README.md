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
quando todos os jogadores tiverem concluído a criação.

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
