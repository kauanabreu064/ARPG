class AcquiredMutation < ApplicationRecord
  belongs_to :character_sheet
  belongs_to :assimilation_event
  enum :status, { active: 0, reverted: 1 }
  validates :mutation_key, inclusion: { in: AssimilationCatalog::MUTATIONS.keys }
end
