require_relative "shop_test_helper"

module PurposeCycleTestHelper
  include ShopTestHelper
  def prepare_purpose_cycle
    prepare_shop
    @campaign.character_creation!
    @other_user = User.create!(email_address: "purpose-other@example.com", password: "password")
    @other = @campaign.campaign_memberships.create!(user: @other_user, role: :player)
    @other.create_character_sheet!(@sheet.attributes.except("id", "campaign_membership_id", "created_at", "updated_at").merge(
      "name" => "Nilo", "personal_purposes_attributes" => [ { "description" => "Segredo de Nilo" }, { "description" => "Reencontrar a família" } ]))
    @legacy = @member.collective_purpose_proposals.first!
    @legacy.update!(description: "Abrigo antigo")
    @other_legacy = @other.collective_purpose_proposals.create!(description: "Ponte antiga")
    @master_legacy = @master.collective_purpose_proposals.create!(description: "Rota antiga")
    [ @member, @other, @master ].each { |member| member.update!(collective_proposals_submitted_at: Time.current) }
    @member.create_collective_purpose_selection!(collective_purpose_proposal: @other_legacy, confirmed_at: Time.current)
    @other.create_collective_purpose_selection!(collective_purpose_proposal: @legacy, confirmed_at: Time.current)
    @campaign.in_progress!
  end

  def fulfill_and_start(token: SecureRandom.uuid)
    ManagePurposeCycles.fulfill(campaign: @campaign, actor: @master.user, reference: @legacy.reference)
    @cycle = ManagePurposeCycles.start(campaign: @campaign, actor: @master.user, token: token)
  end

  def propose_all(cycle = @cycle)
    [ @member.user, @other.user, @master.user ].each do |actor|
      ManagePurposeCycles.change(cycle: cycle, actor: actor, operation: "propose", attributes: { description: "Plano de #{actor.email_address}" })
    end
    cycle.reload
  end

  def cycle_participant(member, cycle = @cycle)
    cycle.participants.find_by!(campaign_membership: member)
  end

  def choose_for(member, target_member, cycle = @cycle)
    ManagePurposeCycles.change(cycle: cycle, actor: member.user, operation: "choose", attributes: { proposal_id: cycle_participant(target_member, cycle).id })
  end
end
