require "test_helper"

class CampaignSynchronizationTest < ActiveSupport::TestCase
  setup do
    @campaign = Campaign.create!(name: "Sincronização")
    @member = @campaign.campaign_memberships.create!(user: users(:one), role: :player)
    @sheet = @member.create_character_sheet!(name: "Lia")
  end

  test "sheet purpose and camp changes invalidate only their campaign" do
    unrelated = campaigns(:two).reload.sync_version
    changed_at = @campaign.reload.updated_at
    assert_changes -> { @campaign.reload.sync_version } do
      @sheet.update!(name: "Lia atualizada")
    end
    assert_changes -> { @campaign.reload.sync_version } do
      @sheet.personal_purposes.create!(description: "Construir um abrigo")
    end
    assert_changes -> { @campaign.reload.sync_version } do
      @campaign.create_camp!(name: "Refúgio")
    end
    assert_equal unrelated, campaigns(:two).reload.sync_version
    assert_equal changed_at, @campaign.reload.updated_at
  end

  test "NPC requests and deletion also invalidate campaign" do
    camp = @campaign.create_camp!(name: "Refúgio")
    npc = camp.camp_npcs.create!(name: "Ana")
    assert_changes -> { @campaign.reload.sync_version } do
      npc.camp_npc_requests.create!(description: "Encontrar remédios")
    end
    assert_changes -> { @campaign.reload.sync_version } do
      npc.destroy!
    end
  end

  test "rolled back mutations do not publish a new revision" do
    before = @campaign.reload.sync_version
    CharacterSheet.transaction do
      @sheet.update!(name: "Não persistir")
      raise ActiveRecord::Rollback
    end
    assert_equal before, @campaign.reload.sync_version
  end
end
