<div align="center">

<img src="public/icon.svg" alt="ARPG" width="96" />

# ARPG

**Mesa virtual para campanhas do RPG _Assimilação_**

Crie campanhas, convide jogadores, monte fichas e conduza a mesa — do primeiro
convite até a última mutação.

[![Acessar o ARPG](https://img.shields.io/badge/acessar-arpg.discloud.dev-7a1f2b?style=for-the-badge)](https://arpg.discloud.dev)

[![CI](https://github.com/kauanabreu064/ARPG/actions/workflows/ci.yml/badge.svg)](https://github.com/kauanabreu064/ARPG/actions/workflows/ci.yml)
[![Deploy](https://github.com/kauanabreu064/ARPG/actions/workflows/deploy-discloud.yml/badge.svg)](https://github.com/kauanabreu064/ARPG/actions/workflows/deploy-discloud.yml)
![Ruby](https://img.shields.io/badge/Ruby-3.4-CC342D?logo=ruby&logoColor=white)
![Rails](https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)
![Hotwire](https://img.shields.io/badge/Hotwire-Turbo%20%2B%20Stimulus-1C1C1C)

🌐 **<https://arpg.discloud.dev>**

<br />

<img src="docs/screenshots/ficha.jpg" alt="Ficha de personagem" />

</div>

---

## Sobre

O **ARPG** é uma aplicação web para organizar mesas do RPG _Assimilação_.
O mestre cria a campanha e convida os jogadores; cada um monta sua ficha com
Instintos, Conhecimentos, Práticas, Características, equipamentos e propósitos.
Durante o jogo, a aplicação acompanha recursos, experiência, inventário,
acampamento e os eventos de Assimilação, guardando um histórico completo de
cada mudança.

A ideia não é substituir os dados e as cartas físicas: a rolagem continua na
mesa, e o ARPG cuida das contas, das regras e da memória da campanha.

## Como funciona

1. **O mestre cria a mesa** e gera convites, um por jogador.
2. **Cada jogador monta a ficha**: aptidões, Características, equipamentos e dois propósitos pessoais.
3. **A mesa combina propósitos coletivos**: todos propõem, cada um adere à proposta de outro participante.
4. **A campanha começa**: recursos, XP, inventário, acampamento e Assimilação passam a ser acompanhados sessão a sessão.
5. **Tudo fica registrado** no histórico, e qualquer versão anterior da ficha pode ser consultada ou restaurada.

## Funcionalidades

| | |
|---|---|
| 🎲 **Campanhas e convites** | Quem cria a campanha é o mestre. Cada convite admite um jogador, inclusive com a campanha em andamento. |
| 📜 **Criação de ficha** | Distribuição de aptidões, Características, compra de níveis com XP inicial, pacotes de equipamento e artefatos do livro. |
| 🤝 **Propósitos coletivos** | Propostas, adesões, ativação por apoio e ciclos recorrentes de novos propósitos. |
| ❤️ **Recursos em jogo** | Saúde, Determinação e Assimilação ajustadas durante a sessão, dentro dos máximos da ficha. |
| ⭐ **Experiência e loja** | O mestre concede ou corrige XP em lote; o jogador evolui aptidões e Características pela loja na ficha, com estorno. |
| 🎒 **Inventário** | Catálogos de equipamentos comuns e artefatos, Qualidade, anotações e propostas de itens personalizados aprovadas pelo mestre. |
| 🏕️ **Acampamento e NPCs** | Base coletiva com reservas, população, defesa e moral, NPCs e requisições. |
| 🧬 **Assimilação assistida** | Registro das rolagens físicas, cartas de repouso e um catálogo de 52 cartas e 273 mutações, com Pressão acumulada. |
| 🕰️ **Histórico e restauração** | Toda mudança guarda o estado anterior da ficha; o jogador pode pedir uma restauração e o mestre decide. |

As regras de cada fluxo estão detalhadas em
[docs/regras-e-fluxos.md](docs/regras-e-fluxos.md).

## Telas

### A ficha

<img src="docs/screenshots/ficha.jpg" alt="Tela principal da ficha" />
<sub><b>Tela principal da ficha</b> — retrato, nome, ocupação, idade, geração, condição atual, Saúde, Determinação, Assimilação e XP.</sub>

<img src="docs/screenshots/aptidoes.jpg" alt="Aptidões da ficha" />
<sub><b>Aptidões</b> — Instintos, Conhecimentos e Práticas lado a lado.</sub>

<img src="docs/screenshots/cabo-de-guerra.jpg" alt="Cabo de guerra" />
<sub><b>Cabo de guerra</b> — Determinação e Assimilação disputando o mesmo espaço, como no livro.</sub>

<table>
  <tr>
    <td width="34%" align="center"><img src="docs/screenshots/carta.jpg" alt="Carta de mutação Ligeiro" /></td>
    <td>
      <b>Cartas de mutação</b><br /><br />
      Cada mutação adquirida vira uma carta na ficha, com arte própria, tipo
      (Evolutiva, Adaptativa, Inoportuna ou Singular), efeito, aumentos
      aplicados e a página do livro. O catálogo tem 52 cartas e 273 mutações.
    </td>
  </tr>
</table>

### A mesa

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/campaigns.jpg" alt="Minhas mesas" /><br /><sub><b>Minhas mesas</b> — todas as campanhas, como mestre ou jogador.</sub></td>
    <td width="50%"><img src="docs/screenshots/mesa.jpg" alt="Painel da mesa" /><br /><sub><b>Painel da mesa</b> — acampamento, propósitos, Assimilação e equipamentos à mão do mestre.</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/escudo.jpg" alt="Escudo do mestre" /><br /><sub><b>Escudo do mestre</b> — consulta rápida das regras durante a sessão.</sub></td>
    <td width="50%"><img src="docs/screenshots/login.jpg" alt="Tela de entrada" /><br /><sub><b>Entrada</b> — cadastro aberto e recuperação de senha.</sub></td>
  </tr>
</table>

## Stack

- **Ruby 3.4** e **Rails 8.1**, com PostgreSQL
- **Hotwire** (Turbo + Stimulus), JavaScript com esbuild e assets com Propshaft
- Solid Cache, Solid Queue e Solid Cable
- **Minitest** e testes de sistema com Selenium
- RuboCop, Brakeman e bundler-audit no CI (GitHub Actions)
- Deploy em container na [Discloud](https://discloud.com)

## Rodando localmente

**Requisitos:** Ruby (`.ruby-version`), Node (`.node-version`) com Yarn,
PostgreSQL com `libpq-dev` e `libvips` para os retratos.

```sh
git clone https://github.com/kauanabreu064/ARPG.git
cd ARPG
bundle install
yarn install
bin/rails db:prepare
bin/dev
```

Acesse <http://localhost:3000> e crie uma conta em **Criar minha conta**.
Por padrão, `config/database.yml` usa o usuário do sistema e os bancos
`arpg_development` e `arpg_test`; credenciais podem vir de `DATABASE_URL`.

<details>
<summary>Criar um usuário pelo console</summary>

```sh
bin/rails console
```

```ruby
User.create!(
  email_address: "jogador@example.com",
  password: "uma-senha-local-forte",
  password_confirmation: "uma-senha-local-forte"
)
```

</details>

## Testes e qualidade

Use um banco exclusivo para testes.

```sh
yarn build
RAILS_ENV=test bin/rails db:prepare
bin/rails test                       # unitários e de integração
node --test test/javascript/*.test.mjs
bin/rails test:system                # Chrome sem janela via Selenium
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit
```

No Linux/WSL, os testes de sistema precisam de `libnss3` e `libasound2t64`.
Em checkouts no Windows, o `.gitattributes` mantém `bin/`, `script/`,
`Dockerfile` e `Procfile*` com fim de linha LF.

## Documentação

- [Regras e fluxos implementados](docs/regras-e-fluxos.md)
- [Panorama do projeto](docs/project-overview.md)
- [Decisões de produto](docs/product-decisions.md)
- [Requisitos futuros](docs/future-requirements.md) e [plano de ação](docs/action-plan.md)
- [Catálogo de Assimilação](docs/assimilation-catalog.md)
- [Deploy na Discloud](docs/discloud-deployment.md) · [Configuração de e-mail](docs/email-setup.md)

---

<div align="center">
<sub>Projeto independente, sem vínculo oficial com os autores de <i>Assimilação RPG</i>.</sub>
</div>
