class DestroyCampaign
  class Error < StandardError; end

  def self.call(campaign:, actor:, confirmation:)
    campaign.with_lock do
      raise ActiveRecord::RecordNotFound unless campaign.campaign_memberships.exists?(user: actor, role: :master)
      raise Error, "Digite o nome exato da mesa para confirmar a exclusão." unless confirmation.to_s == campaign.name

      members = campaign.campaign_memberships.select(:id)
      sheets = CharacterSheet.where(campaign_membership_id: members)
      sheet_ids = sheets.select(:id)
      # History/restoration and purpose choices reference each other; detach those cycles first.
      CharacterSheetHistoryEntry.where(character_sheet_id: sheet_ids).update_all(restoration_request_id: nil)
      CharacterSheetRestorationRequest.where(character_sheet_id: sheet_ids).delete_all
      CharacterSheetHistoryEntry.where(character_sheet_id: sheet_ids).delete_all
      AcquiredMutation.where(character_sheet_id: sheet_ids).delete_all
      AssimilationEvent.where(character_sheet_id: sheet_ids).delete_all
      ShopPurchase.where(character_sheet_id: sheet_ids).delete_all
      ShopCharacteristicRequest.where(character_sheet_id: sheet_ids).delete_all
      proposals = EquipmentProposal.where(character_sheet_id: sheet_ids)
      proposals.update_all(revision_of_id: nil)
      proposals.delete_all
      sheets.destroy_all
      ExperienceAdjustment.where(campaign: campaign).delete_all
      participants = PurposeCycleParticipant.where(campaign_membership_id: members)
      participants.update_all(selected_participant_id: nil, replacement_participant_id: nil, renewed_in_cycle_id: nil)
      participants.delete_all
      CollectivePurposeSelection.where(campaign_membership_id: members).delete_all
      CollectivePurposeProposal.where(campaign_membership_id: members).update_all(renewed_in_cycle_id: nil)
      campaign.destroy!
    end
  end
end
