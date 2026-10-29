module CampTestHelper
  def prepare_camp
    @campaign = campaigns(:one)
    @campaign.in_progress!
    @player = users(:one)
    @master = users(:two)
    @campaign.campaign_memberships.create!(user: @master, role: :master)
  end

  def camp_change(operation, actor: @master, **attributes)
    npc_id = attributes.delete(:npc_id)
    request_id = attributes.delete(:request_id)
    current = @campaign.reload.camp || @campaign.build_camp
    ManageCamp.call(campaign: @campaign, actor: actor, operation: operation, revision: current.revision,
      attributes: attributes, npc_id: npc_id, request_id: request_id)
  end

  def current_camp
    @campaign.reload.camp || @campaign.build_camp
  end
end
