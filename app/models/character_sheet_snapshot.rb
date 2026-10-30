class CharacterSheetSnapshot
  Purpose = Data.define(:description, :active) do
    def active?
      active
    end
  end

  attr_reader :data, :sheet
  delegate_missing_to :sheet

  def self.capture(sheet)
    membership = sheet.campaign_membership
    selection = membership.collective_purpose_selection
    purposes = membership.current_collective_purposes
    {
      "schema_version" => 1,
      "attributes" => sheet.attributes,
      "personal_purposes" => sheet.personal_purposes.order(:id).map(&:attributes),
      "assimilation_events" => sheet.assimilation_events.order(:id).map(&:attributes),
      "acquired_mutations" => sheet.acquired_mutations.order(:id).map(&:attributes),
      "shop_purchases" => sheet.shop_purchases.order(:id).map(&:attributes),
      "membership" => membership.attributes,
      "purpose_cycle_participations" => PurposeCycleParticipant.where(campaign_membership: membership).order(:id).map { |participant| participant.attributes.merge("cycle_number" => participant.purpose_cycle.number, "cycle_status" => participant.purpose_cycle.status) },
      "collective_proposals" => membership.collective_purpose_proposals.order(:id).map(&:attributes),
      "collective_selection" => selection&.attributes,
      "collective_purposes" => purposes.map { |purpose| purpose.attributes.merge("active" => purpose.active?) },
      "presentation" => {
        "late_arrival_setup" => LateArrivalSetup.find_by(campaign_membership_id: membership.id)&.attributes,
        "assimilation_events" => sheet.assimilation_events.order(:id).map { |event| event.attributes.slice("id", "kind", "status", "level", "symbols", "spent", "cards", "raw_symbols", "roll_modifiers", "roll_justification") },
        "mutations" => sheet.acquired_mutations.active.order(:id).map { |mutation| mutation.attributes.slice("name", "card_name", "description", "cost", "bonuses") },
        "inventory" => sheet.current_inventory,
        "campaign_name" => membership.campaign.name,
        "actor_name" => membership.user.email_address,
        "equipment_package" => sheet.equipment_package,
        "extra_equipment" => sheet.initial_extra_equipment,
        "artifact" => sheet.initial_artifact,
        "characteristics" => sheet.display_characteristics,
        "aptitudes" => (InitialAptitudeAdvancement::APTITUDES + %w[influence perception potency reaction resolution sagacity]).to_h { |key| [ key, sheet.aptitude_value(key) ] },
        "maximum_health" => sheet.maximum_health,
        "health_per_level" => sheet.health_per_level,
        "health_status" => sheet.health_status
      }
    }.as_json
  end

  def self.fingerprint(snapshot)
    Digest::SHA256.hexdigest(JSON.generate(canonical(snapshot)))
  end

  def self.canonical(value)
    case value
    when Hash then value.keys.sort.to_h { |key| [ key, canonical(value[key]) ] }
    when Array then value.map { |item| canonical(item) }
    else value
    end
  end

  def self.individual_changes(before, after)
    left = before.fetch("attributes").except("id", "campaign_membership_id", "created_at", "updated_at")
    right = after.fetch("attributes").except("id", "campaign_membership_id", "created_at", "updated_at")
    left["personal_purposes"] = before.fetch("personal_purposes").map { |purpose| purpose.fetch("description") }
    right["personal_purposes"] = after.fetch("personal_purposes").map { |purpose| purpose.fetch("description") }
    (left.keys | right.keys).filter_map do |key|
      [ key, [ left[key], right[key] ] ] if left[key] != right[key]
    end.to_h
  end

  def initialize(data)
    @data = data.deep_dup
    @sheet = CharacterSheet.new(@data.fetch("attributes"))
    @sheet.readonly!
  end

  def current_inventory
    presentation.fetch("inventory") { sheet.current_inventory }
  end

  def presentation
    data.fetch("presentation")
  end

  def campaign_name
    presentation.fetch("campaign_name")
  end

  def personal_purposes
    data.fetch("personal_purposes").map do |attributes|
      purpose = PersonalPurpose.new(attributes)
      purpose.readonly!
      purpose
    end
  end

  def collective_purposes
    data.fetch("collective_purposes").map { |attributes| Purpose.new(attributes.fetch("description"), attributes.fetch("active")) }
  end

  def equipment_package
    presentation["equipment_package"]
  end

  def initial_extra_equipment
    presentation.fetch("extra_equipment")
  end

  def initial_artifact
    presentation["artifact"]
  end

  def display_characteristics
    presentation.fetch("characteristics")
  end

  def aptitude_value(attribute)
    presentation.fetch("aptitudes").fetch(attribute.to_s)
  end

  def maximum_health
    presentation.fetch("maximum_health")
  end

  def health_per_level
    presentation.fetch("health_per_level")
  end

  def health_status
    presentation["health_status"]
  end
end
