# Publicação na Discloud

O Rails roda na Discloud; o PostgreSQL permanece no Neon. A migração usa o banco existente e não executa seeds nem cria contas. O Render deve permanecer disponível até a validação do novo endereço.

## Preparar

1. Reservar o subdomínio no painel e ajustar `ID` em `discloud.config` (sem `.discloud.app` ou `.discloud.dev`).
2. Usar runtime Ruby compatível com Rails 8.1 (Ruby >= 3.2). Confirmar a versão nos logs antes de concluir a migração.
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

Endereço atribuído pela Discloud: `https://arpg.discloud.dev` (ID `arpg`, 2048 MB). O painel pode exibir links `.app`; confirmar o domínio efetivo antes de configurar `APP_HOST`. As credenciais ficam somente nas variáveis privadas da aplicação. Após salvar mudanças de ambiente, conferir se o processo recebeu a configuração; recriar o ambiente quando necessário.

Validação em 04/11/2026: `/up` retornou HTTP 200; login com conta existente, campanha, ficha, acampamento e histórico foram abertos com sucesso, sem alterar os registros da campanha. O Render foi mantido como alternativa de retorno. O runtime `latest` desta instalação informou Ruby 4.0.9; os testes locais e o CI foram executados com Ruby 3.4.10, portanto a validação remota cobre os fluxos consultados, não toda a suíte nessa versão do runtime.
