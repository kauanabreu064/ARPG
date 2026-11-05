# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_04_020000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "acquired_mutations", force: :cascade do |t|
    t.bigint "assimilation_event_id", null: false
    t.jsonb "bonuses", default: {}, null: false
    t.string "card_name", null: false
    t.bigint "character_sheet_id", null: false
    t.jsonb "cost", null: false
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.string "mutation_key", null: false
    t.string "name", null: false
    t.string "request_token", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["assimilation_event_id"], name: "index_acquired_mutations_on_assimilation_event_id"
    t.index ["character_sheet_id", "mutation_key"], name: "one_active_mutation_per_sheet", unique: true, where: "(status = 0)"
    t.index ["character_sheet_id", "request_token"], name: "idx_on_character_sheet_id_request_token_afefbcd656", unique: true
    t.index ["character_sheet_id"], name: "index_acquired_mutations_on_character_sheet_id"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_database_objects", primary_key: "key", id: :string, force: :cascade do |t|
    t.binary "data", null: false
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "assimilation_events", force: :cascade do |t|
    t.jsonb "after_levels", null: false
    t.jsonb "allowed_singular_cards", default: [], null: false
    t.jsonb "before_levels", null: false
    t.jsonb "cards", default: {}, null: false
    t.bigint "character_sheet_id", null: false
    t.boolean "clarity_of_purpose", default: false, null: false
    t.datetime "created_at", null: false
    t.integer "kind", null: false
    t.integer "level", null: false
    t.jsonb "raw_symbols", default: {}, null: false
    t.string "request_token", null: false
    t.text "roll_justification", default: "", null: false
    t.jsonb "roll_modifiers", default: {}, null: false
    t.jsonb "spent", default: {"A" => 0, "B" => 0, "C" => 0}, null: false
    t.bigint "started_by_id", null: false
    t.integer "status", default: 0, null: false
    t.jsonb "symbols", default: {}, null: false
    t.datetime "updated_at", null: false
    t.index ["character_sheet_id", "request_token"], name: "idx_on_character_sheet_id_request_token_7749606cfc", unique: true
    t.index ["character_sheet_id"], name: "index_assimilation_events_on_character_sheet_id"
    t.index ["character_sheet_id"], name: "one_initial_assimilation_per_sheet", unique: true, where: "((kind = 0) AND (status <> ALL (ARRAY[4, 5])))"
    t.index ["started_by_id"], name: "index_assimilation_events_on_started_by_id"
  end

  create_table "camp_history_entries", force: :cascade do |t|
    t.bigint "actor_id", null: false
    t.string "actor_name", null: false
    t.jsonb "after_state", null: false
    t.jsonb "before_state", null: false
    t.bigint "camp_id", null: false
    t.datetime "created_at", null: false
    t.string "event_label", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_camp_history_entries_on_actor_id"
    t.index ["camp_id"], name: "index_camp_history_entries_on_camp_id"
  end

  create_table "camp_npc_requests", force: :cascade do |t|
    t.bigint "camp_npc_id", null: false
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["camp_npc_id"], name: "index_camp_npc_requests_on_camp_npc_id"
  end

  create_table "camp_npcs", force: :cascade do |t|
    t.bigint "camp_id", null: false
    t.datetime "created_at", null: false
    t.integer "health_current"
    t.integer "health_maximum"
    t.string "name", null: false
    t.text "notes", default: "", null: false
    t.text "satisfaction", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["camp_id"], name: "index_camp_npcs_on_camp_id"
  end

  create_table "campaign_invitations", force: :cascade do |t|
    t.bigint "campaign_id", null: false
    t.datetime "created_at", null: false
    t.string "creation_token"
    t.datetime "updated_at", null: false
    t.datetime "used_at"
    t.index ["campaign_id", "creation_token"], name: "index_campaign_invitations_on_campaign_id_and_creation_token", unique: true
    t.index ["campaign_id"], name: "index_campaign_invitations_on_campaign_id"
  end

  create_table "campaign_memberships", force: :cascade do |t|
    t.bigint "campaign_id", null: false
    t.datetime "collective_proposals_submitted_at"
    t.datetime "created_at", null: false
    t.boolean "joined_after_start", default: false, null: false
    t.integer "role", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["campaign_id"], name: "index_campaign_memberships_on_campaign_id"
    t.index ["user_id", "campaign_id"], name: "index_campaign_memberships_on_user_id_and_campaign_id", unique: true
    t.index ["user_id"], name: "index_campaign_memberships_on_user_id"
  end

  create_table "campaigns", force: :cascade do |t|
    t.datetime "collective_preparation_authorized_at"
    t.datetime "created_at", null: false
    t.string "creation_token"
    t.boolean "initial_equipment_extras_allowed", default: false, null: false
    t.integer "initial_equipment_scarcity_limit"
    t.string "name", null: false
    t.integer "status", default: 0, null: false
    t.bigint "sync_version", default: 0, null: false
    t.datetime "updated_at", null: false
    t.datetime "initial_equipment_rules_confirmed_at"
    t.index ["creation_token"], name: "index_campaigns_on_creation_token", unique: true
  end

  create_table "camps", force: :cascade do |t|
    t.integer "belligerence"
    t.bigint "campaign_id", null: false
    t.datetime "created_at", null: false
    t.integer "defense"
    t.string "location"
    t.integer "mobility"
    t.integer "morale"
    t.string "name", default: "Acampamento", null: false
    t.text "notes", default: "", null: false
    t.integer "population"
    t.integer "population_capacity"
    t.integer "reserves_capacity"
    t.jsonb "resources", default: {}, null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id"], name: "index_camps_on_campaign_id", unique: true
  end

  create_table "character_sheet_history_entries", force: :cascade do |t|
    t.bigint "actor_id", null: false
    t.string "actor_name"
    t.jsonb "before_snapshot", null: false
    t.bigint "character_sheet_id", null: false
    t.datetime "created_at", null: false
    t.string "event_type", default: "resource_update", null: false
    t.bigint "experience_adjustment_id"
    t.jsonb "field_changes", default: {}, null: false
    t.jsonb "resource_changes", null: false
    t.bigint "restoration_request_id"
    t.bigint "shop_purchase_id"
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_character_sheet_history_entries_on_actor_id"
    t.index ["character_sheet_id"], name: "index_character_sheet_history_entries_on_character_sheet_id"
    t.index ["experience_adjustment_id"], name: "idx_on_experience_adjustment_id_8e33e64168"
    t.index ["restoration_request_id"], name: "idx_on_restoration_request_id_12da9932de", unique: true
    t.index ["shop_purchase_id"], name: "index_character_sheet_history_entries_on_shop_purchase_id"
  end

  create_table "character_sheet_restoration_requests", force: :cascade do |t|
    t.bigint "character_sheet_id", null: false
    t.datetime "created_at", null: false
    t.bigint "history_entry_id", null: false
    t.bigint "requested_by_id", null: false
    t.jsonb "requested_snapshot", null: false
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.jsonb "reviewed_snapshot"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["character_sheet_id", "history_entry_id", "requested_by_id"], name: "unique_pending_sheet_restore_request", unique: true, where: "(status = 0)"
    t.index ["character_sheet_id"], name: "idx_on_character_sheet_id_df06886cb7"
    t.index ["history_entry_id"], name: "index_character_sheet_restoration_requests_on_history_entry_id"
    t.index ["requested_by_id"], name: "index_character_sheet_restoration_requests_on_requested_by_id"
    t.index ["reviewed_by_id"], name: "index_character_sheet_restoration_requests_on_reviewed_by_id"
  end

  create_table "character_sheets", force: :cascade do |t|
    t.boolean "advanced_stage_applied", default: false, null: false
    t.boolean "advanced_stage_approved", default: false, null: false
    t.integer "age"
    t.integer "assimilation_level", default: 1, null: false
    t.integer "assimilation_points"
    t.integer "assimilation_pressure", default: 0, null: false
    t.integer "athletics", default: 0, null: false
    t.integer "biology", default: 0, null: false
    t.jsonb "campaign_aptitude_upgrades", default: {}, null: false
    t.jsonb "campaign_characteristic_keys", default: [], null: false
    t.bigint "campaign_membership_id", null: false
    t.jsonb "characteristic_keys", default: [], null: false
    t.datetime "created_at", null: false
    t.boolean "creation_completed", default: false, null: false
    t.integer "determination_level", default: 9, null: false
    t.integer "determination_points"
    t.integer "engineering", default: 0, null: false
    t.integer "erudition", default: 0, null: false
    t.integer "experience_points", default: 7, null: false
    t.integer "expression", default: 0, null: false
    t.integer "generation"
    t.integer "geography", default: 0, null: false
    t.integer "health_points"
    t.integer "influence", default: 1, null: false
    t.jsonb "initial_aptitude_upgrades", default: {}, null: false
    t.string "initial_artifact_key"
    t.integer "initial_assimilation_level"
    t.string "initial_equipment_package"
    t.jsonb "initial_extra_equipment_keys", default: [], null: false
    t.jsonb "inventory_items"
    t.string "keen_sense"
    t.boolean "late_arrival_bonus_applied", default: false, null: false
    t.jsonb "manual_aptitude_adjustments", default: {}, null: false
    t.integer "manufacturing", default: 0, null: false
    t.integer "medicine", default: 0, null: false
    t.jsonb "mutation_bonuses", default: {}, null: false
    t.string "name"
    t.text "occupation"
    t.integer "perception", default: 1, null: false
    t.integer "potency", default: 1, null: false
    t.integer "reaction", default: 1, null: false
    t.integer "resolution", default: 1, null: false
    t.integer "sagacity", default: 1, null: false
    t.integer "security", default: 0, null: false
    t.text "significant_event"
    t.integer "stealth", default: 0, null: false
    t.integer "survival", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "weapons", default: 0, null: false
    t.index ["campaign_membership_id"], name: "index_character_sheets_on_campaign_membership_id", unique: true
  end

  create_table "collective_purpose_proposals", force: :cascade do |t|
    t.bigint "campaign_membership_id", null: false
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.datetime "fulfilled_at"
    t.bigint "fulfilled_by_id"
    t.bigint "renewed_in_cycle_id"
    t.datetime "updated_at", null: false
    t.index ["campaign_membership_id"], name: "index_collective_purpose_proposals_on_campaign_membership_id"
    t.index ["fulfilled_by_id"], name: "index_collective_purpose_proposals_on_fulfilled_by_id"
    t.index ["renewed_in_cycle_id"], name: "index_collective_purpose_proposals_on_renewed_in_cycle_id"
  end

  create_table "collective_purpose_selections", force: :cascade do |t|
    t.bigint "campaign_membership_id", null: false
    t.bigint "collective_purpose_proposal_id", null: false
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.bigint "replacement_proposal_id"
    t.datetime "updated_at", null: false
    t.index ["campaign_membership_id"], name: "index_collective_purpose_selections_on_campaign_membership_id", unique: true
    t.index ["collective_purpose_proposal_id"], name: "idx_on_collective_purpose_proposal_id_3d3a0c5aff"
    t.index ["replacement_proposal_id"], name: "index_collective_purpose_selections_on_replacement_proposal_id"
  end

  create_table "equipment_proposals", force: :cascade do |t|
    t.bigint "character_sheet_id", null: false
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.text "effects", default: "", null: false
    t.integer "kind", null: false
    t.string "name", limit: 200, null: false
    t.integer "quality", default: 3, null: false
    t.string "request_token", limit: 36, null: false
    t.bigint "requested_by_id", null: false
    t.text "review_comment", default: "", null: false
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.bigint "revision_of_id"
    t.integer "scarcity", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["character_sheet_id", "request_token"], name: "idx_on_character_sheet_id_request_token_77b49dba2f", unique: true
    t.index ["character_sheet_id"], name: "index_equipment_proposals_on_character_sheet_id"
    t.index ["requested_by_id"], name: "index_equipment_proposals_on_requested_by_id"
    t.index ["reviewed_by_id"], name: "index_equipment_proposals_on_reviewed_by_id"
    t.index ["revision_of_id"], name: "index_equipment_proposals_on_revision_of_id"
    t.index ["status"], name: "index_equipment_proposals_on_status"
  end

  create_table "experience_adjustments", force: :cascade do |t|
    t.bigint "actor_id", null: false
    t.integer "amount", null: false
    t.bigint "campaign_id", null: false
    t.datetime "created_at", null: false
    t.string "direction", null: false
    t.string "request_token", null: false
    t.jsonb "target_membership_ids", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_experience_adjustments_on_actor_id"
    t.index ["campaign_id", "request_token"], name: "index_experience_adjustments_on_campaign_id_and_request_token", unique: true
    t.index ["campaign_id"], name: "index_experience_adjustments_on_campaign_id"
  end

  create_table "late_arrival_setups", force: :cascade do |t|
    t.integer "additional_xp", default: 0, null: false
    t.bigint "campaign_membership_id", null: false
    t.datetime "confirmed_at"
    t.bigint "confirmed_by_id"
    t.datetime "created_at", null: false
    t.jsonb "items", default: [], null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_id", null: false
    t.index ["campaign_membership_id"], name: "index_late_arrival_setups_on_campaign_membership_id", unique: true
    t.index ["confirmed_by_id"], name: "index_late_arrival_setups_on_confirmed_by_id"
    t.index ["updated_by_id"], name: "index_late_arrival_setups_on_updated_by_id"
  end

  create_table "personal_purposes", force: :cascade do |t|
    t.bigint "character_sheet_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.datetime "updated_at", null: false
    t.index ["character_sheet_id"], name: "index_personal_purposes_on_character_sheet_id"
  end

  create_table "purpose_activity_entries", force: :cascade do |t|
    t.bigint "actor_id", null: false
    t.string "actor_name", null: false
    t.bigint "campaign_id", null: false
    t.datetime "created_at", null: false
    t.jsonb "details", default: {}, null: false
    t.string "event_label", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_purpose_activity_entries_on_actor_id"
    t.index ["campaign_id"], name: "index_purpose_activity_entries_on_campaign_id"
  end

  create_table "purpose_cycle_participants", force: :cascade do |t|
    t.bigint "campaign_membership_id", null: false
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.datetime "fulfilled_at"
    t.bigint "fulfilled_by_id"
    t.bigint "purpose_cycle_id", null: false
    t.bigint "renewed_in_cycle_id"
    t.bigint "replacement_participant_id"
    t.integer "role", null: false
    t.bigint "selected_participant_id"
    t.datetime "submitted_at"
    t.datetime "updated_at", null: false
    t.index ["campaign_membership_id"], name: "index_purpose_cycle_participants_on_campaign_membership_id"
    t.index ["fulfilled_by_id"], name: "index_purpose_cycle_participants_on_fulfilled_by_id"
    t.index ["purpose_cycle_id", "campaign_membership_id"], name: "one_participant_per_purpose_cycle", unique: true
    t.index ["purpose_cycle_id"], name: "index_purpose_cycle_participants_on_purpose_cycle_id"
    t.index ["renewed_in_cycle_id"], name: "index_purpose_cycle_participants_on_renewed_in_cycle_id"
    t.index ["replacement_participant_id"], name: "index_purpose_cycle_participants_on_replacement_participant_id"
    t.index ["selected_participant_id"], name: "index_purpose_cycle_participants_on_selected_participant_id"
  end

  create_table "purpose_cycles", force: :cascade do |t|
    t.bigint "campaign_id", null: false
    t.datetime "created_at", null: false
    t.integer "number", null: false
    t.string "request_token", null: false
    t.bigint "started_by_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id", "number"], name: "index_purpose_cycles_on_campaign_id_and_number", unique: true
    t.index ["campaign_id", "request_token"], name: "index_purpose_cycles_on_campaign_id_and_request_token", unique: true
    t.index ["campaign_id"], name: "index_purpose_cycles_on_campaign_id"
    t.index ["campaign_id"], name: "one_open_purpose_cycle", unique: true, where: "(status = ANY (ARRAY[0, 1]))"
    t.index ["started_by_id"], name: "index_purpose_cycles_on_started_by_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "shop_characteristic_requests", force: :cascade do |t|
    t.bigint "character_sheet_id", null: false
    t.datetime "created_at", null: false
    t.string "item_key", null: false
    t.bigint "requested_by_id", null: false
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.string "sense"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["character_sheet_id", "item_key"], name: "one_open_shop_characteristic_request", unique: true, where: "(status = ANY (ARRAY[0, 1]))"
    t.index ["character_sheet_id"], name: "index_shop_characteristic_requests_on_character_sheet_id"
    t.index ["requested_by_id"], name: "index_shop_characteristic_requests_on_requested_by_id"
    t.index ["reviewed_by_id"], name: "index_shop_characteristic_requests_on_reviewed_by_id"
  end

  create_table "shop_purchases", force: :cascade do |t|
    t.integer "campaign_step"
    t.bigint "character_sheet_id", null: false
    t.bigint "characteristic_request_id"
    t.integer "cost", null: false
    t.datetime "created_at", null: false
    t.integer "from_level"
    t.string "item_key", null: false
    t.string "item_name", null: false
    t.string "kind", null: false
    t.datetime "refunded_at"
    t.string "request_token", null: false
    t.string "sense"
    t.integer "status", default: 0, null: false
    t.integer "to_level"
    t.datetime "updated_at", null: false
    t.index ["character_sheet_id", "request_token"], name: "index_shop_purchases_on_character_sheet_id_and_request_token", unique: true
    t.index ["character_sheet_id"], name: "index_shop_purchases_on_character_sheet_id"
    t.index ["characteristic_request_id"], name: "index_shop_purchases_on_characteristic_request_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "acquired_mutations", "assimilation_events"
  add_foreign_key "acquired_mutations", "character_sheets"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "assimilation_events", "character_sheets"
  add_foreign_key "assimilation_events", "users", column: "started_by_id"
  add_foreign_key "camp_history_entries", "camps"
  add_foreign_key "camp_history_entries", "users", column: "actor_id"
  add_foreign_key "camp_npc_requests", "camp_npcs"
  add_foreign_key "camp_npcs", "camps"
  add_foreign_key "campaign_invitations", "campaigns"
  add_foreign_key "campaign_memberships", "campaigns"
  add_foreign_key "campaign_memberships", "users"
  add_foreign_key "camps", "campaigns"
  add_foreign_key "character_sheet_history_entries", "character_sheet_restoration_requests", column: "restoration_request_id"
  add_foreign_key "character_sheet_history_entries", "character_sheets"
  add_foreign_key "character_sheet_history_entries", "experience_adjustments"
  add_foreign_key "character_sheet_history_entries", "shop_purchases"
  add_foreign_key "character_sheet_history_entries", "users", column: "actor_id"
  add_foreign_key "character_sheet_restoration_requests", "character_sheet_history_entries", column: "history_entry_id"
  add_foreign_key "character_sheet_restoration_requests", "character_sheets"
  add_foreign_key "character_sheet_restoration_requests", "users", column: "requested_by_id"
  add_foreign_key "character_sheet_restoration_requests", "users", column: "reviewed_by_id"
  add_foreign_key "character_sheets", "campaign_memberships"
  add_foreign_key "collective_purpose_proposals", "campaign_memberships"
  add_foreign_key "collective_purpose_proposals", "purpose_cycles", column: "renewed_in_cycle_id"
  add_foreign_key "collective_purpose_proposals", "users", column: "fulfilled_by_id"
  add_foreign_key "collective_purpose_selections", "campaign_memberships"
  add_foreign_key "collective_purpose_selections", "collective_purpose_proposals"
  add_foreign_key "collective_purpose_selections", "collective_purpose_proposals", column: "replacement_proposal_id"
  add_foreign_key "equipment_proposals", "character_sheets"
  add_foreign_key "equipment_proposals", "equipment_proposals", column: "revision_of_id"
  add_foreign_key "equipment_proposals", "users", column: "requested_by_id"
  add_foreign_key "equipment_proposals", "users", column: "reviewed_by_id"
  add_foreign_key "experience_adjustments", "campaigns"
  add_foreign_key "experience_adjustments", "users", column: "actor_id"
  add_foreign_key "late_arrival_setups", "campaign_memberships"
  add_foreign_key "late_arrival_setups", "users", column: "confirmed_by_id"
  add_foreign_key "late_arrival_setups", "users", column: "updated_by_id"
  add_foreign_key "personal_purposes", "character_sheets"
  add_foreign_key "purpose_activity_entries", "campaigns"
  add_foreign_key "purpose_activity_entries", "users", column: "actor_id"
  add_foreign_key "purpose_cycle_participants", "campaign_memberships"
  add_foreign_key "purpose_cycle_participants", "purpose_cycle_participants", column: "replacement_participant_id"
  add_foreign_key "purpose_cycle_participants", "purpose_cycle_participants", column: "selected_participant_id"
  add_foreign_key "purpose_cycle_participants", "purpose_cycles"
  add_foreign_key "purpose_cycle_participants", "purpose_cycles", column: "renewed_in_cycle_id"
  add_foreign_key "purpose_cycle_participants", "users", column: "fulfilled_by_id"
  add_foreign_key "purpose_cycles", "campaigns"
  add_foreign_key "purpose_cycles", "users", column: "started_by_id"
  add_foreign_key "sessions", "users"
  add_foreign_key "shop_characteristic_requests", "character_sheets"
  add_foreign_key "shop_characteristic_requests", "users", column: "requested_by_id"
  add_foreign_key "shop_characteristic_requests", "users", column: "reviewed_by_id"
  add_foreign_key "shop_purchases", "character_sheets"
  add_foreign_key "shop_purchases", "shop_characteristic_requests", column: "characteristic_request_id"
end
