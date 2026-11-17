# Troca de senha da própria conta (usuário já autenticado).
class PasswordChangesController < ApplicationController
  rate_limit to: 8, within: 3.minutes, only: :update,
    with: -> { redirect_to edit_password_change_path, alert: "Muitas tentativas. Aguarde alguns minutos e tente novamente." }

  def edit
  end

  def update
    user = Current.user
    current = params[:current_password].to_s
    password = params[:password].to_s
    confirmation = params[:password_confirmation].to_s

    if !user.authenticate(current)
      fail_with "A senha atual não confere."
    elsif password != confirmation
      fail_with "As duas senhas novas precisam ser iguais."
    elsif password == current
      fail_with "Escolha uma senha diferente da atual."
    else
      user.resetting_password = true
      if user.update(password: password, password_confirmation: confirmation)
        user.sessions.where.not(id: Current.session.id).destroy_all
        redirect_to campaigns_path, notice: "Senha alterada. Os outros acessos à sua conta foram encerrados."
      else
        fail_with user.errors.map(&:message).first || "Não foi possível alterar a senha."
      end
    end
  end

  private

  def fail_with(message)
    flash.now[:alert] = message
    render :edit, status: :unprocessable_entity
  end
end
