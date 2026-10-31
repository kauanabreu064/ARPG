class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    mail subject: "Recupere seu acesso — Assimilação", to: user.email_address
  end
end
