# Revisão inicial — 28/10/2026

Base: commit `8c998f8` da branch padrão de `kauanabreu064/ARPG`.
Revisão de rotas, modelos, controllers, autenticação, telas principais,
schema/migrações, testes, dependências, Dockerfile e CI. Ambiente local
preparado com Ruby 3.4.10, Bundler 2.6.9, Node 24.19.0, Yarn 1.22.22,
Foreman e PostgreSQL 17.6. As 125 gems do lockfile foram instaladas.

## Implementado nesta continuação

- Aceitação de convite movida para `CampaignInvitation#accept_by`.
- Bloqueio da linha do convite com `with_lock`, que recarrega seu estado,
  verifica uso e mantém criação do participante e consumo na mesma transação.
  Antes, duas requisições podiam validar `used_at` antes de qualquer consumo.
- Participante existente recebe a mensagem atual e não consome o convite.
- Testes de regressão para sucesso, instância desatualizada, participante
  existente, reutilização via HTTP e rollback se o banco rejeitar o consumo.
  O teste de instância desatualizada não substitui um teste concorrente real.
- Campos numéricos vazios agora geram erros de validação, sem exceções nas
  somas e comparações da ficha, inclusive no callback de conclusão.
- Regressões para os 20 atributos numéricos em rascunho e conclusão,
  recursos preenchidos com níveis vazios e resposta HTTP 422 sem persistência.
- `Procfile.dev` usa `--watch=forever` para manter o watcher do esbuild ativo
  quando o processo é iniciado sem stdin interativo.
- Auditoria identificou vulnerabilidades em `crass` e `net-ssh`; atualizados
  respectivamente de 1.0.7 para 1.0.8 e de 7.3.3 para 7.3.8.
- README substituído por instruções concretas de preparação e verificação.

## Pendências prioritárias

1. **Exclusão de participantes com ficha pode falhar por chave estrangeira.**
   `CampaignMembership` usa `has_one :character_sheet` sem `dependent`, mas
   campanhas e usuários destroem seus participantes. Definir a política de
   exclusão e testar também os propósitos associados.
2. **Estado da campanha é controlado parcialmente pela interface.**
   O botão de convite só aparece durante criação, mas o endpoint permite gerar
   convites em outros estados. Definir regras para entrada tardia e edição de
   fichas concluídas antes de adicionar bloqueios no servidor.
3. **Propósitos coletivos estão incompletos.** Há modelo e tabela de propostas,
   mas não há fluxo de rotas, controller ou tela para jogadores e mestre.
4. **Cobertura limitada.** A maioria dos testes de modelos e os testes de
   sistema são placeholders. Cobrir limites da ficha, autorização entre mesas,
   e concorrência real de convites e criação de ficha usando PostgreSQL.

## Preparação para produção

- `config/database.yml` referencia bancos/migrações de cache, fila e cable,
  mas os schemas/migrações correspondentes não estão no repositório.
  Verificar quais adaptadores serão usados antes de provisionar esses bancos.
- O mailer ainda aponta para `example.com` e não tem SMTP configurado.
- HTTPS e proteção por hosts estão comentados; configurar conforme a hospedagem.
- Não há cadastro público nem seeds funcionais de usuários; documentado no README.
- `bin/setup` não verifica falha do comando Yarn; usar falha explícita no setup.
- O build Docker usa Yarn `latest`, enquanto o lockfile é do Yarn clássico;
  fixar uma versão compatível e validar o build.
- CI de testes não prepara explicitamente Node/Yarn nem compila o JavaScript
  referenciado pelo layout. Validar assets em ambiente limpo.
- A suíte de testes de sistema atual não cobre nenhum fluxo ativo.

## Interface e organização

O CSS e a home ainda são os arquivos padrão. O layout global exibe apenas
`flash[:alert]`; mensagens de sucesso com `notice` não aparecem nas telas de
campanha. Há um arquivo avulso `heet.biology = 2` na raiz, aparentemente um
registro manual; revisar seu conteúdo antes de removê-lo.

## Validação desta entrega

- Bancos `arpg_development` e `arpg_test` criados e preparados.
- Build JavaScript concluído com o lockfile preservado.
- Suíte Rails: 83 testes e 234 assertions, sem falhas, erros ou skips.
- RuboCop: 75 arquivos inspecionados, sem infrações.
- Brakeman 8.0.6: 79 verificações, sem erros ou alertas.
- Auditoria de gems repetida após as atualizações de segurança.
- HTTP real: `/up`, login e lista autenticada de mesas retornaram 200.
- `git diff --check` passou.

O clone e as alterações agora estão em `/home/kauan/arpg`, com permissões
corrigidas. Ferramentas e dados locais ficam em `.local-tools/`, ignorado pelo
Git. As credenciais do usuário de desenvolvimento estão no arquivo privado
`.local-tools/login.txt`. Nenhuma alteração foi enviada ao GitHub.
