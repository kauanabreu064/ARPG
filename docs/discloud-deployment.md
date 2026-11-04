# Publicação na Discloud

O Rails roda na Discloud; o PostgreSQL permanece no Neon. A migração usa o banco existente e não executa seeds nem cria contas. O Render deve permanecer disponível até a validação do novo endereço.

## Preparar

1. Reservar o subdomínio no painel e ajustar `ID` em `discloud.config` (sem `.discloud.app` ou `.discloud.dev`).
2. Usar runtime Ruby compatível com Rails 8.1 (Ruby >= 3.2). Confirmar a versão nos logs antes de concluir a migração.
3. Executar `bin/package-discloud` no ambiente de desenvolvimento com Ruby, Node, Yarn e dependências instalados. O ZIP em `tmp/arpg-discloud.zip` contém arquivos versionados e assets compilados. Não contém credenciais, banco local ou retratos locais.
4. Publicar esse ZIP no painel. A alocação inicial é 2048 MB, podendo ser revista conforme consumo observado; não é necessário alocar todo o plano Ruby a um processo.

## Variáveis privadas no painel

- `DATABASE_URL`: conexão pooled do banco Neon existente.
- `DATABASE_URL_UNPOOLED`: conexão direta do mesmo banco, usada nas migrations.
- `SECRET_KEY_BASE`: chave Rails; manter a chave da instalação atual evita invalidar assinaturas já emitidas.
- `APP_HOST`: endereço final da Discloud, sem protocolo.
- `BUNDLE_WITHOUT=development:test`: instalar apenas dependências de produção.

O inicializador carrega o `.env` gerado pelo painel, configura produção, proxy HTTPS e porta 8080. Saúde: `/up`. Retratos e recuperação por e-mail continuam desativados até configurar armazenamento persistente e SMTP. Não enviar `BOOTSTRAP_PASSWORD` ou credenciais de desenvolvimento.

## Validar e atualizar

Confirmar `/up`, login existente, campanhas, ficha, estilos/JavaScript e atualização entre sessões. Não modificar fichas reais apenas para testar. Ao atualizar código, gerar um novo pacote e usar a atualização da aplicação existente. O fluxo ZIP mantém as versões de `Gemfile.lock` e dispensa Node na hospedagem. Integração automática do GitHub exige um processo adicional de compilação de assets antes da publicação.

Após validar, divulgar o novo endereço. Ao voltar ao Render, usar o mesmo banco; não restaurar um backup antigo sobre alterações feitas durante o teste. Não apagar o banco nem o serviço antigo como parte da validação.
