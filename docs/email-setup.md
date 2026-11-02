# E-mails de recuperação

O fluxo de recuperação existe e é coberto por testes. A entrega real depende do domínio/remetente e de um provedor SMTP definidos pelo responsável pelo projeto.

Configure no ambiente do servidor, nunca no Git:

- `APP_HOST`: domínio público do site, sem protocolo ou caminho.
- `MAILER_FROM`: remetente autorizado, por exemplo `Assimilação <contato@seudominio.com>`.
- `SMTP_ADDRESS`: servidor de envio do provedor.
- `SMTP_PORT`: porta com STARTTLS, por padrão 587.
- `SMTP_DOMAIN`: domínio usado no HELO, por padrão APP_HOST.
- `SMTP_USERNAME` e `SMTP_PASSWORD`: credenciais do provedor.

A configuração exige STARTTLS e propaga erros de entrega para o sistema de tarefas. Use a porta STARTTLS do provedor; porta 465 com TLS implícito não corresponde a esta configuração.

Um endereço comum pode servir para teste se o provedor permitir SMTP autenticado. Para publicação, registre um domínio e verifique o remetente no serviço de envio, incluindo os registros DNS que ele solicitar. Uma caixa de e-mail para receber mensagens é opcional e independente do serviço transacional do site.

Depois de configurar, solicite a recuperação com uma conta de teste e confira a chegada do e-mail e o domínio HTTPS no link. Não compartilhe senha comum da conta; use credencial de envio ou senha de aplicativo conforme o provedor. O diretório `storage/` precisa de volume persistente e backup para preservar os retratos após deploy.
