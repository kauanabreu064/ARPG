require "test_helper"
require_relative "../test_helpers/purpose_cycle_test_helper"

class PurposeCyclesControllerTest < ActionDispatch::IntegrationTest
  include PurposeCycleTestHelper
  setup do
    prepare_purpose_cycle
    sign_in_as(@master.user)
  end

  test "master sees individual purposes records completion and starts cycle" do
    get campaign_purpose_cycles_url(@campaign)
    assert_response :success
    assert_select "section#individual-purposes", count: 1
    assert_select "section#individual-purposes li", text: "Segredo de Nilo"
    patch fulfill_campaign_purpose_cycles_url(@campaign), params: { reference: @legacy.reference }
    assert @legacy.reload.fulfilled?
    post campaign_purpose_cycles_url(@campaign), params: { request_token: SecureRandom.uuid }
    @cycle = @campaign.purpose_cycles.last!
    assert_redirected_to campaign_purpose_cycle_url(@campaign, @cycle)
    get campaign_purpose_cycle_url(@campaign, @cycle)
    assert_response :success
    assert_select "input[name=operation][value=propose]", count: 1
  end

  test "player can propose and choose others without access to private purposes or master actions" do
    fulfill_and_start
    sign_in_as(@member.user)
    get campaign_purpose_cycles_url(@campaign)
    assert_select "section#individual-purposes", count: 0
    assert_select "body", text: /Segredo de Nilo/, count: 0
    patch fulfill_campaign_purpose_cycles_url(@campaign), params: { reference: @other_legacy.reference }
    assert_response :not_found
    post campaign_purpose_cycles_url(@campaign), params: { request_token: SecureRandom.uuid }
    assert_response :not_found
    patch campaign_purpose_cycle_url(@campaign, @cycle), params: { operation: "propose", purpose_cycle: { description: "Plano da Lia", campaign_membership_id: @other.id, role: "master" } }
    assert_response :redirect
    assert_equal "Plano da Lia", cycle_participant(@member).description
    assert_equal "", cycle_participant(@other).description
    [ @other.user, @master.user ].each do |actor|
      ManagePurposeCycles.change(cycle: @cycle, actor: actor, operation: "propose", attributes: { description: "Plano de #{actor.id}" })
    end
    get campaign_purpose_cycle_url(@campaign, @cycle)
    assert_select "select[name='purpose_cycle[proposal_id]'] option[value='#{cycle_participant(@member).id}']", count: 0
    patch campaign_purpose_cycle_url(@campaign, @cycle), params: { operation: "choose", purpose_cycle: { proposal_id: cycle_participant(@other).id } }
    assert cycle_participant(@member).confirmed_at
    get campaign_character_sheet_url(@campaign)
    assert_response :success
    assert_select "section#collective-purposes li", count: 3
    get history_campaign_purpose_cycles_url(@campaign)
    assert_response :success
  end

  test "foreign campaigns reject cycle access changes and fulfillment references" do
    fulfill_and_start
    get campaign_purpose_cycle_url(campaigns(:two), @cycle)
    assert_response :not_found
    patch fulfill_campaign_purpose_cycles_url(campaigns(:two)), params: { reference: @legacy.reference }
    assert_response :not_found
    sign_in_as(@member.user)
    get history_campaign_purpose_cycles_url(campaigns(:two))
    assert_response :not_found
  end

  test "finished campaign remains readable without write forms" do
    fulfill_and_start
    @campaign.finished!
    get campaign_purpose_cycle_url(@campaign, @cycle)
    assert_response :success
    assert_select "main form", count: 0
    get campaign_purpose_cycles_url(@campaign)
    assert_response :success
    assert_select "main form", count: 0
    assert_no_difference("PurposeActivityEntry.count") do
      patch fulfill_campaign_purpose_cycles_url(@campaign), params: { reference: @other_legacy.reference }
    end
    assert_response :redirect
  end

  test "submitting a choice or proposal without a value answers with a message instead of failing" do
    fulfill_and_start
    sign_in_as(@member.user)
    patch campaign_purpose_cycle_url(@campaign, @cycle), params: { operation: "propose" }
    assert_redirected_to campaign_purpose_cycle_url(@campaign, @cycle)
    assert flash[:alert].present?
    propose_all
    patch campaign_purpose_cycle_url(@campaign, @cycle), params: { operation: "choose" }
    assert_redirected_to campaign_purpose_cycle_url(@campaign, @cycle)
    assert flash[:alert].present?
  end
end
