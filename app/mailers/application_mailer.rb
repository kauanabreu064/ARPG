class ApplicationMailer < ActionMailer::Base
  # Sem MAILER_FROM, usa o domínio público do app (APP_HOST) em vez de um endereço de exemplo.
  default from: ENV["MAILER_FROM"].presence ||
    (ENV["APP_HOST"].present? ? "Assimilação <nao-responda@#{ENV["APP_HOST"]}>" : "from@example.com")
  layout "mailer"
end
