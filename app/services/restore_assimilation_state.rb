class RestoreAssimilationState
  def self.call(sheet:, snapshot:)
    events = sheet.assimilation_events.order(:id).lock.to_a
    mutations = sheet.acquired_mutations.order(:id).lock.to_a
    saved_events = snapshot.fetch("assimilation_events", []).index_by { |event| event.fetch("id") }
    saved_mutations = snapshot.fetch("acquired_mutations", []).index_by { |mutation| mutation.fetch("id") }
    unless (saved_events.keys - events.map(&:id)).empty? && (saved_mutations.keys - mutations.map(&:id)).empty?
      sheet.errors.add(:base, "Um registro histórico de Assimilação não foi encontrado.")
      raise ActiveRecord::RecordInvalid.new(sheet)
    end
    sheet.assimilation_events.update_all(status: AssimilationEvent.statuses.fetch("reverted"))
    sheet.acquired_mutations.update_all(status: AcquiredMutation.statuses.fetch("reverted"))
    events.each do |event|
      saved = saved_events[event.id]
      next unless saved
      event.reload.update!(saved.slice("status", "symbols", "cards", "spent", "clarity_of_purpose", "raw_symbols", "roll_modifiers", "roll_justification"))
    end
    mutations.each do |mutation|
      saved = saved_mutations[mutation.id]
      mutation.reload.update!(status: saved.fetch("status")) if saved
    end
  end
end
