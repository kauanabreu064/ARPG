# Publicação na Discloud

O Rails roda na Discloud; o PostgreSQL permanece no Neon. A migração usa o banco existente e não executa seeds nem cria contas. O Render deve permanecer disponível até a validação do novo endereço.

## Preparar

1. Reservar o subdomínio no painel e ajustar `ID` em `discloud.config` (sem `.discloud.app` ou `.discloud.dev`).
2. Usar runtime Ruby compatível com Rails 8.1 (Ruby >= 3.2). Para Ruby, a Discloud só oferece `latest`, `3.1.0` e `2.7.5`; por isso o app usa `VERSION=latest` (série 4.0 em novembro de 2026) e o CI roda os testes também em Ruby 4.0, além da versão do `.ruby-version`. O início do app escreve "Iniciando com Ruby X" no log, para notar quando o runtime mudar.
3. Executar `bin/package-discloud` no ambiente de desenvolvimento com Ruby, Node, Yarn e dependências instalados. O ZIP em `tmp/arpg-discloud.zip` contém arquivos versionados e assets compilados. Não contém credenciais, banco local ou retratos locais. Os retratos publicados ficam no PostgreSQL e permanecem após novos deploys.
4. Publicar esse ZIP no painel na primeira instalação. As próximas atualizações podem sair automaticamente do GitHub. A alocação inicial é 2048 MB, podendo ser revista conforme consumo observado; não é necessário alocar todo o plano Ruby a um processo.

## Variáveis privadas no painel

- `DATABASE_URL`: conexão pooled do banco Neon existente.
- `DATABASE_URL_UNPOOLED`: conexão direta do mesmo banco, usada nas migrations.
- `SECRET_KEY_BASE`: chave Rails; manter a chave da instalação atual evita invalidar assinaturas já emitidas.
- `APP_HOST`: endereço final da Discloud, sem protocolo.
- `BUNDLE_WITHOUT=development:test`: instalar apenas dependências de produção.

O inicializador carrega o `.env` gerado pelo painel, configura produção, proxy HTTPS e porta 8080. Saúde: `/up`. Retratos e recuperação por e-mail continuam desativados até configurar armazenamento persistente e SMTP. Não enviar `BOOTSTRAP_PASSWORD` ou credenciais de desenvolvimento.

## Validar e atualizar

Confirmar `/up`, login existente, campanhas, ficha, estilos/JavaScript e atualização entre sessões. Não modificar fichas reais apenas para testar. Ao atualizar código, o GitHub Actions executa o CI, compila os assets, monta o mesmo ZIP e atualiza a aplicação existente. O fluxo ZIP mantém as versões de `Gemfile.lock` e dispensa Node na hospedagem.

### Ativar publicação automática pelo GitHub

1. Na Discloud, copie seu **API token**. Ele dá acesso à conta inteira; não o cole no código, em issues ou em mensagens.
2. No GitHub do repositório ARPG, abra **Settings → Secrets and variables → Actions → New repository secret** e crie `DISCLOUD_TOKEN` com esse token. As variáveis privadas da aplicação, como `DATABASE_URL` e `SECRET_KEY_BASE`, continuam somente no painel da Discloud.
3. Em **Actions → Deploy Discloud → Run workflow**, execute uma vez para validar. A publicação automática ocorre após o workflow **CI** passar em cada push para `main`. Pull requests e CI com falha não publicam.

O workflow atualiza apenas o aplicativo `arpg`; não cria outro nem executa seeds. Para voltar a uma versão anterior, use **Run workflow** no commit adequado ou publique manualmente o ZIP anterior. O histórico e os logs ficam em **Actions → Deploy Discloud**.

Após validar, divulgar o novo endereço. Ao voltar ao Render, usar o mesmo banco; não restaurar um backup antigo sobre alterações feitas durante o teste. Não apagar o banco nem o serviço antigo como parte da validação.

## Instalação pessoal

Endereço: `https://arpg.discloud.dev` (ID `arpg`, 2048 MB).

**De onde vem o domínio.** O `discloud.config` só leva o nome (`ID=arpg`). Se o app fica em `.discloud.app` ou `.discloud.dev` é decidido pela Discloud **quando o site é publicado pela primeira vez**; não há opção no `discloud.config`, no código, no deploy ou no formulário de subdomínio para escolher. Em 17/11/2026, no painel: o subdomínio `arpg.discloud.dev` aparece "Em uso" em **Domínios** e não pode ser removido; em **Configurações → Rede Pública** o endereço é somente leitura. Passar a `.app` exigiria apagar o app e publicar de novo (fora do ar, variáveis recadastradas, sem garantia de receber `.app`), por isso o endereço `.dev` foi mantido.

Para um endereço fixo diferente, use um domínio próprio ([domínio personalizado](https://docs.discloud.com/en/api-and-integrations/custom-domain)), que se vincula ao app existente. Depois, ajuste `APP_HOST` nas variáveis do app e `DISCLOUD_APP_URL` no GitHub.

O app não restringe o host (`config.hosts` não está ativo): responde em qualquer endereço que a Discloud encaminhar. `APP_HOST` só monta links absolutos dos e-mails.

**No GitHub.** O workflow usa `https://arpg.discloud.dev` como endereço do ambiente `production`; a variável de repositório `DISCLOUD_APP_URL` (**Settings → Secrets and variables → Actions → Variables**) substitui esse valor. Depois de cada publicação, o passo **Check public address** confere o DNS e o `/up` desse endereço. Se falhar, ele só gera um aviso: a publicação já foi aceita e não é desfeita.

Validação em 04/11/2026: `/up` retornou HTTP 200; login com conta existente, campanha, ficha, acampamento e histórico foram abertos com sucesso, sem alterar os registros da campanha. O Render foi mantido como alternativa de retorno. O runtime `latest` desta instalação informou Ruby 4.0.9; os testes locais e o CI foram executados com Ruby 3.4.10, portanto a validação remota cobre os fluxos consultados, não toda a suíte nessa versão do runtime.
