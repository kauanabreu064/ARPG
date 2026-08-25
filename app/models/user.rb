class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_one :character_sheet
  
  normalizes :email_address, with: ->(e) { e.strip.downcase }
  enum :role, { player: 0, master: 1 }
end
