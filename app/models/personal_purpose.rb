class PersonalPurpose < ApplicationRecord
  belongs_to :character_sheet
  validates :description, presence: { message: "precisa ser preenchido antes de concluir a ficha" }, if: -> { character_sheet&.creation_completed? }
end
