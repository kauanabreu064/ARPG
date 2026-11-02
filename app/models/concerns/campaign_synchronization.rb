module CampaignSynchronization
  extend ActiveSupport::Concern

  included do
    before_save :remember_sync_campaign
    before_destroy :remember_sync_campaign
    after_commit :advance_campaign_sync_version
  end

  private

  def sync_campaign_id
    if is_a?(Campaign)
      id
    elsif has_attribute?(:campaign_id)
      self[:campaign_id]
    elsif has_attribute?(:campaign_membership_id)
      CampaignMembership.where(id: self[:campaign_membership_id]).pick(:campaign_id)
    elsif has_attribute?(:character_sheet_id)
      CharacterSheet.joins(:campaign_membership).where(id: self[:character_sheet_id]).pick("campaign_memberships.campaign_id")
    elsif has_attribute?(:camp_id)
      Camp.where(id: self[:camp_id]).pick(:campaign_id)
    elsif has_attribute?(:camp_npc_id)
      CampNpc.joins(:camp).where(id: self[:camp_npc_id]).pick("camps.campaign_id")
    end
  end

  def remember_sync_campaign
    @sync_campaign_id = sync_campaign_id
  end

  def advance_campaign_sync_version
    campaign_id = @sync_campaign_id || sync_campaign_id
    Campaign.where(id: campaign_id).update_all("sync_version = sync_version + 1") if campaign_id
  end
end
