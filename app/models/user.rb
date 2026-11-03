class User < ApplicationRecord
  attr_accessor :registering, :resetting_password
  validates :email_address, length: { maximum: 254, message: "Use um e-mail com até 254 caracteres." }, if: :registering
  validates :email_address, presence: { message: "Informe seu e-mail." },
    format: { with: URI::MailTo::EMAIL_REGEXP, message: "Informe um e-mail válido.", allow_blank: true },
    uniqueness: { case_sensitive: false, message: "Este e-mail já tem uma conta. Entre com sua senha." }, if: :registering
  validates :password, length: { minimum: 8, message: "Use uma senha com pelo menos 8 caracteres." }, if: -> { registering || resetting_password }
  validates :password_confirmation, presence: { message: "Repita sua senha para confirmar." }, if: -> { registering || resetting_password }

  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :campaign_memberships, dependent: :destroy
  has_many :campaigns, through: :campaign_memberships
  has_many :character_sheets, through: :campaign_memberships

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
