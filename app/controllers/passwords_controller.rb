class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :require_recovery_enabled
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "Muitas tentativas. Aguarde alguns minutos e tente novamente." }

  def new
  end

  def create
    if user = User.find_by(email_address: params[:email_address])
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to new_session_path, notice: "Se houver uma conta com esse e-mail, enviaremos um link para recuperar sua senha."
  end

  def edit
  end

  def update
    @user.resetting_password = true
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Sua senha foi atualizada. Entre com a nova senha."
    else
      redirect_to edit_password_path(params[:token]), alert: "Não foi possível salvar. Confira se as duas senhas são iguais e use pelo menos 8 caracteres."
    end
  end

  private
    def require_recovery_enabled
      if ENV["PASSWORD_RECOVERY_ENABLED"] == "false"
        redirect_to new_session_path, alert: "A recuperação por e-mail está desativada neste ambiente de teste."
      end
    end

    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      redirect_to new_password_path, alert: "Este link de recuperação é inválido ou expirou. Solicite um novo link."
    end
end
