class AddAssimilationRollModifiers < ActiveRecord::Migration[8.1]
  def change
    add_column :assimilation_events, :raw_symbols, :jsonb, null: false, default: {}
    add_column :assimilation_events, :roll_modifiers, :jsonb, null: false, default: {}
    add_column :assimilation_events, :roll_justification, :text, null: false, default: ""
  end
end
