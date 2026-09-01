class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  
  has_many :campaign_memberships, dependent: :destroy
  has_many :campaigns, through: :campaign_memberships
  has_many :character_sheets, through: :campaign_memberships

  has_one :character_sheet

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  enum :role, { player: 0, master: 1 }
end
