class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  before_action :redirect_signed_in_user
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_registration_path, alert: "Muitas tentativas. Aguarde alguns minutos e tente novamente." }

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.expect(user: [ :email_address, :password, :password_confirmation ]))
    @user.registering = true
    if @user.save
      start_new_session_for(@user)
      redirect_to after_authentication_url, notice: "Conta criada. Bem-vindo à sua próxima história!"
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    @user.errors.add(:email_address, "Este e-mail já tem uma conta. Entre com sua senha.")
    render :new, status: :unprocessable_entity
  end

  private

  def redirect_signed_in_user
    redirect_to campaigns_path if authenticated?
  end
end
