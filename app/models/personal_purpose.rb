class PersonalPurpose < ApplicationRecord
  belongs_to :character_sheet
  validates :description, presence: true
end
