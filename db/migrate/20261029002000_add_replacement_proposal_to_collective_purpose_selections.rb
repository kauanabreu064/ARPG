class AddReplacementProposalToCollectivePurposeSelections < ActiveRecord::Migration[8.1]
  def change
    add_reference :collective_purpose_selections, :replacement_proposal,
      foreign_key: { to_table: :collective_purpose_proposals }
  end
end
