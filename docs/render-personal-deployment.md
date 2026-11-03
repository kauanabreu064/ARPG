# Teste pessoal gratuito no Render + Neon

Use um Web Service do repositório ARPG com plano **Free**, runtime Docker e comando Docker `./bin/render-start`. Health check: `/up`. O plano de banco Neon deve permanecer **Free**. Não crie um banco temporário no Render.

Variáveis secretas no Render:

- `DATABASE_URL`: conexão pooled do Neon.
- `DATABASE_URL_UNPOOLED`: conexão direta para migrations.
- `SECRET_KEY_BASE`: chave aleatória exclusiva desta instalação.
- `BOOTSTRAP_EMAIL` e `BOOTSTRAP_PASSWORD`: conta inicial. O script nunca altera senhas existentes. Remova ambas do painel após confirmar o primeiro login.

Outras variáveis:

- `SINGLE_DATABASE=true`: usa apenas um banco, sem exigir bancos extras de cache, filas ou cable.
- `RAILS_MAX_THREADS=3`, `WEB_CONCURRENCY=0`: um processo com memória limitada.
- `PORTRAIT_UPLOADS_ENABLED=false`: mantém imagens locais fora do teste remoto até configurar armazenamento persistente. O sistema de arquivos gratuito do Render é temporário.
- `PASSWORD_RECOVERY_ENABLED=false`: bloqueia a recuperação por e-mail, inclusive o uso de links emitidos anteriormente, neste teste.
- `APP_HOST`: hostname `.onrender.com` fornecido pelo serviço, sem protocolo.

O banco online começa vazio. Dados e logins locais não são enviados automaticamente. Não execute seeds de desenvolvimento no site publicado. O script de inicialização aplica migrations com a URL direta, cria opcionalmente a primeira conta, e inicia Puma com a conexão pooled.

O site usa HTTPS e cookies seguros em produção. As melhorias locais de retrato continuam disponíveis no desenvolvimento. O servidor gratuito pode dormir quando ocioso e tem cotas; nunca selecione upgrade ou recursos pagos sem decisão explícita do responsável.
