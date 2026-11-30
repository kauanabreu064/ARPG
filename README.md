<div align="center">

<img src="public/icon.svg" alt="ARPG" width="96" />

# ARPG

**A web app for running campaigns of the tabletop RPG _Assimilação_**

Create campaigns, invite players, build character sheets and run the table —
from the first invitation to the last mutation.

[![Open ARPG](https://img.shields.io/badge/live%20demo-arpg.discloud.dev-7a1f2b?style=for-the-badge)](https://arpg.discloud.dev)

[![CI](https://github.com/kauanabreu064/ARPG/actions/workflows/ci.yml/badge.svg)](https://github.com/kauanabreu064/ARPG/actions/workflows/ci.yml)
[![Deploy](https://github.com/kauanabreu064/ARPG/actions/workflows/deploy-discloud.yml/badge.svg)](https://github.com/kauanabreu064/ARPG/actions/workflows/deploy-discloud.yml)
![Ruby](https://img.shields.io/badge/Ruby-3.4%20%7C%204.0-CC342D?logo=ruby&logoColor=white)
![Rails](https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-esbuild-F7DF1E?logo=javascript&logoColor=black)

🌐 **<https://arpg.discloud.dev>**

<br />

<img src="docs/screenshots/ficha.jpg" alt="Character sheet" />

</div>

---

## About

**ARPG** is a full-stack web application for groups that play _Assimilação_, a
Brazilian tabletop RPG. It is not just a character-sheet viewer: it models the
whole campaign — accounts, campaigns with per-campaign roles, invitations,
character creation, shared group goals, experience, inventory, the group's camp
and the in-game "Assimilation" events — and keeps a full history of every
change to a character.

The game master (GM) creates a campaign and invites players. Each player builds
a character; during play, the app tracks resources and progression and enforces
the rulebook's constraints. Dice and physical cards stay on the table; ARPG
handles the bookkeeping, the rules and the campaign's memory.

## How it works

1. **The GM creates a campaign** and generates invitations, one per player.
2. **Each player builds a character**: attributes, traits, starting equipment and two personal goals.
3. **The group agrees on shared goals**: everyone proposes one and backs someone else's.
4. **The campaign starts**: health, determination, Assimilation, XP, inventory and the camp are tracked session by session.
5. **Everything is recorded**: any earlier version of a sheet can be viewed, and the player can ask the GM to restore it.

## Features

| | |
|---|---|
| 🎲 **Campaigns and invitations** | The creator of a campaign is its GM. Each invitation link admits one player, including after the campaign has started. |
| 📜 **Character creation** | Attribute distribution, traits with prerequisites, starting XP upgrades, equipment packages and artifacts from the rulebook. |
| 🤝 **Shared goals** | Proposals, endorsements, activation rules and recurring cycles of new goals. |
| ❤️ **In-session resources** | Health, Determination and Assimilation adjusted during play, always within the sheet's limits. |
| ⭐ **Experience and shop** | The GM grants or corrects XP for several players at once; players spend it in an in-sheet shop, with refunds and GM approval for traits. |
| 🎒 **Inventory** | Item catalogs, quality levels, notes, and custom items proposed by players and approved by the GM. |
| 🏕️ **Camp and NPCs** | A shared base with supplies, population, defense and morale, plus NPCs and their requests. |
| 🧬 **Assimilation events** | Records physical dice rolls and cards, then applies purchases from a catalog of 52 cards and 273 mutations. |
| 🕰️ **History and restoration** | Every change stores the sheet's previous state; players can request a restoration and the GM approves or rejects it. |

The detailed game rules behind each flow are documented (in Portuguese) in
[docs/regras-e-fluxos.md](docs/regras-e-fluxos.md).

## Screenshots

### The character sheet

<img src="docs/screenshots/ficha.jpg" alt="Main character sheet screen" />
<sub><b>Main sheet screen</b> — portrait, name, occupation, age, generation, current condition, Health, Determination, Assimilation and XP.</sub>

<img src="docs/screenshots/aptidoes.jpg" alt="Character aptitudes" />
<sub><b>Aptitudes</b> — Instincts, Knowledge and Practices side by side.</sub>

<img src="docs/screenshots/cabo-de-guerra.jpg" alt="Tug of war between Determination and Assimilation" />
<sub><b>Tug of war</b> — Determination and Assimilation competing for the same track, as in the rulebook.</sub>

<table>
  <tr>
    <td width="34%" align="center"><img src="docs/screenshots/carta.jpg" alt="Mutation card: Ligeiro" /></td>
    <td>
      <b>Mutation cards</b><br /><br />
      Each mutation a character acquires becomes a card on the sheet, with its
      own art, type (Evolutiva, Adaptativa, Inoportuna or Singular), effect,
      applied bonuses and rulebook page. The catalog has 52 cards and 273
      mutations.
    </td>
  </tr>
</table>

### The table

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/campaigns.jpg" alt="My campaigns" /><br /><sub><b>My campaigns</b> — every campaign, as GM or as player.</sub></td>
    <td width="50%"><img src="docs/screenshots/mesa.jpg" alt="Campaign dashboard" /><br /><sub><b>Campaign dashboard</b> — camp, goals, Assimilation and equipment at the GM's fingertips.</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/escudo.jpg" alt="GM screen" /><br /><sub><b>GM screen</b> — quick rules reference during the session.</sub></td>
    <td width="50%"><img src="docs/screenshots/login.jpg" alt="Sign-in page" /><br /><sub><b>Sign-in</b> — open registration for new players and GMs.</sub></td>
  </tr>
</table>

## Architecture

ARPG is a server-rendered **Ruby on Rails 8.1** monolith backed by **PostgreSQL**.

- **Controllers** stay thin: they authenticate, scope the request to the current
  user's campaigns and delegate.
- **Service objects** (`app/services`) own every operation that touches several
  records — granting XP, shop purchases and refunds, Assimilation events,
  inventory changes, camp management, goal cycles, restorations.
- **Models and concerns** (`app/models`) hold validations and rules that belong
  to a single entity, such as character creation limits or inventory.
- **Rule catalogs** (traits, equipment, artifacts, the 52 cards) live as JSON in
  `config/` and are loaded once, keeping game content separate from code.
- **Front end**: ERB views with plain JavaScript modules bundled by esbuild, and
  JavaScript unit tests run with Node's built-in test runner.
- **Multi-user updates**: each campaign has a version counter that is bumped
  after every committed change. Open pages poll a small endpoint and reload when
  it changes, while skipping pages where the user is still editing a form.

| Layer | Technology |
|---|---|
| Language / framework | Ruby 3.4 (CI also runs Ruby 4.0), Rails 8.1 |
| Database | PostgreSQL (hosted on Neon in production) |
| Front end | ERB, CSS, JavaScript bundled with esbuild, Propshaft |
| Background / cache | Solid Queue, Solid Cache, Solid Cable |
| Auth | Rails' built-in session authentication with `has_secure_password` |
| Tests | Minitest (models, controllers, system tests with Selenium), `node --test` |
| Quality and security | RuboCop, Brakeman, bundler-audit, Dependabot |
| CI/CD | GitHub Actions → [Discloud](https://discloud.com) |

## Technical Challenges & Engineering Decisions

### 1. Per-campaign authorization

**Problem.** There is no global "GM" or "player" account. The same user can run
one campaign and play in another, and must never see or change data from a
campaign they don't belong to. Some data, like other players' personal goals,
is visible only to the GM.

**Decision.** Roles live on `CampaignMembership` (`master` / `player`), with a
unique index that prevents duplicate memberships. Every controller loads data
starting from `Current.user.campaigns`, so another campaign's records are never
found in the first place. Role checks raise `ActiveRecord::RecordNotFound`, so a
forbidden resource answers 404 and does not reveal that it exists. Services check
the role again inside their database lock, so the rule holds even if a service is
called from somewhere else. Invitations are signed, purpose-scoped tokens
(`signed_id`) that can only be used once. Sign-in, sign-up and password endpoints
are rate-limited.

**Why.** Scoping through the user's own associations makes access control the
default path, not an extra check that could be forgotten on a new action.

### 2. Business rules out of the controllers

**Problem.** The rulebook is dense: costs that double per level, prerequisites
between traits, symbol budgets in Assimilation events, goals that only activate
with enough support. Spread across controllers, this would be hard to test and
change.

**Decision.** One service object per operation (`ExperienceShop`,
`ManageAssimilation`, `AdjustCampaignExperience`,
`ReviewCharacterSheetRestoration`, …), with rules for a single entity in model
concerns and game content in JSON catalogs. Controllers translate the result into
a redirect or an error message.

**Why.** Each rule has a single home that can be tested without HTTP, and the
same operation behaves identically wherever it is triggered.

### 3. Data consistency under concurrent use

**Problem.** Several people use the same campaign at once. A GM granting XP to
four players, a player buying a trait while the GM changes their XP, or a form
submitted twice could leave balances or history out of sync.

**Decision.**
- Multi-record operations run in a single transaction with row locks
  (`with_lock`). When several character sheets are involved, they are locked in
  a fixed order (`order(:id).lock`) to avoid deadlocks.
- Every change and its history entry are written in the same transaction: if
  the history can't be saved, the change is rolled back.
- Operations that create something carry a client-generated request token stored
  under a unique index, so a resubmitted form returns the original result
  instead of applying it twice.
- Forms for shared data (the camp, inventories) include a revision hash of the
  state they were rendered from. If someone else changed the data in the
  meantime, the save is rejected and the user sees the current state.
- Batch XP changes are all-or-nothing: if any player would end up with a
  negative balance, nothing is applied.

**Why.** These are the cases where a silent mistake would be noticed only much
later, at the table, when it is hard to tell what happened.

### 4. Version history and restoration

**Problem.** Players and GMs make mistakes, so changes need to be reversible,
but restoring a sheet must not undo things that belong to the whole group or to
other players.

**Decision.** Each history entry stores a JSON snapshot of the full sheet
before the change (`CharacterSheetSnapshot`), versioned with a `schema_version`
and including the data needed to render the old sheet as it looked. A player
requests a restoration; only the GM can approve it. The review screen gets a
signed token tied to a SHA-256 fingerprint of the sheet's current state: if the
sheet changes while the GM is reviewing, the token no longer matches and the GM
has to confirm again with the up-to-date comparison. Approval restores the
sheet's own data (attributes, personal goals, XP, purchases, mutations) and
leaves group data such as shared goals and the camp untouched. It also reconciles
shop purchases, so XP is never refunded twice.

**Why.** Restoring an old state is easy; doing it without overwriting newer
work, or double-counting resources, is what made this feature hard.

### 5. Testing and quality checks

**Decision.** Minitest covers models, services and controllers, including access
checks such as players trying to open GM-only pages. Selenium system tests
exercise the GM → invitation → player → character sheet journey and catch layout
regressions at several screen widths. The front-end modules have their own unit
tests with `node --test`. RuboCop, Brakeman and bundler-audit run on every pull
request.

**Example.** When Chrome 158 started rejecting the wildcard origin that Capybara
uses to clear browser storage between tests, every system test failed with
`* is not a valid URL`. The fix in `test/application_system_test_case.rb`
clears cookies browser-wide and the remaining storage on the test server's own
origin, without changing application code.

### 6. CI/CD and deployment

**Decision.** GitHub Actions runs linting, security scans, the test suite on
both Ruby 3.4 and Ruby 4.0, and the system tests. The hosting provider only
offers its latest Ruby (4.0) for Rails apps, so the second Ruby version in CI
catches incompatibilities before they reach production.

Deployment is a separate workflow that runs only when CI succeeds on a push to
`main`. It checks out the exact commit that was tested, precompiles assets,
packages the app and updates the existing Discloud application. Deploys never
overlap (concurrency group), the upload is retried on the provider's timeout
errors, and the workflow finishes by checking the `/up` health endpoint. Secrets
live only in GitHub Actions and in the hosting panel, never in the repository.

## Project status

ARPG is running at <https://arpg.discloud.dev>. A few things are intentionally
manual or not finished yet:

- Dice rolls, card draws and many situational effects are resolved at the table;
  the app records the results and applies the parts the rules define precisely.
- Password reset by e-mail is turned off in the hosted instance until an SMTP
  provider is configured.
- Planned work, such as step-by-step character creation and item transfers
  between players, is tracked in [docs/future-requirements.md](docs/future-requirements.md)
  and is not implemented yet.

## Running locally

**Requirements:** Ruby (see `.ruby-version`), Node (see `.node-version`) with
Yarn, PostgreSQL with `libpq-dev`, and `libvips` for portrait processing.

```sh
git clone https://github.com/kauanabreu064/ARPG.git
cd ARPG
bundle install
yarn install
bin/rails db:prepare
bin/dev
```

Open <http://localhost:3000> and create an account with **Criar minha conta**
(the interface is in Portuguese). By default, `config/database.yml` uses your
system user and the `arpg_development` and `arpg_test` databases; credentials
can be supplied through `DATABASE_URL`.

<details>
<summary>Create a user from the console</summary>

```sh
bin/rails console
```

```ruby
User.create!(
  email_address: "player@example.com",
  password: "a-strong-local-password",
  password_confirmation: "a-strong-local-password"
)
```

</details>

## Tests and quality checks

Use a dedicated database for tests.

```sh
yarn build
RAILS_ENV=test bin/rails db:prepare
bin/rails test                       # models, services and controllers
node --test test/javascript/*.test.mjs
bin/rails test:system                # headless Chrome via Selenium
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit
```

On Linux/WSL, system tests need `libnss3` and `libasound2t64`. On Windows
checkouts, `.gitattributes` keeps `bin/`, `script/`, `Dockerfile` and
`Procfile*` with LF line endings.

## Documentation

The project documentation is written in Portuguese.

- [Implemented rules and flows](docs/regras-e-fluxos.md)
- [Project overview](docs/project-overview.md)
- [Product decisions](docs/product-decisions.md)
- [Future requirements](docs/future-requirements.md) and [action plan](docs/action-plan.md)
- [Assimilation catalog](docs/assimilation-catalog.md)
- [Deploying to Discloud](docs/discloud-deployment.md) · [E-mail setup](docs/email-setup.md)

---

<div align="center">
<sub>Independent project, not affiliated with the authors of <i>Assimilação RPG</i>.</sub>
</div>
