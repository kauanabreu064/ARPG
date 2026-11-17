require "test_helper"

class InitialEquipmentRulesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @membership = campaign_memberships(:one)
    @campaign = @membership.campaign
    @campaign.character_creation!
    @membership.update!(role: :master)
    sign_in_as(@membership.user)
  end

  test "extras default to disabled with no invented scarcity ceiling" do
    assert_not @campaign.initial_equipment_extras_allowed?
    assert_nil @campaign.initial_equipment_scarcity_limit
  end

  test "master enables and disables extras during preparation" do
    @campaign.campaign_memberships.create!(user: users(:two), role: :player)
    get edit_campaign_initial_equipment_rules_url(@campaign)
    assert_response :success
    save_rules(true, 3)
    assert_redirected_to campaign_url(@campaign)
    assert @campaign.reload.initial_equipment_extras_allowed?
    assert_equal 3, @campaign.initial_equipment_scarcity_limit
    follow_redirect!
    assert_select "#initial-equipment-rules p", text: /Teto de Escassez: 3/
    save_rules(false, "")
    assert_not @campaign.reload.initial_equipment_extras_allowed?
    assert_nil @campaign.initial_equipment_scarcity_limit
  end

  test "enabled extras require an integer ceiling from zero through six" do
    [ nil, -1, 7, 1.5 ].each do |limit|
      save_rules(true, limit)
      assert_response :unprocessable_entity
      assert_not @campaign.reload.initial_equipment_extras_allowed?
    end
    [ 0, 6 ].each do |limit|
      save_rules(true, limit)
      assert_redirected_to campaign_url(@campaign)
      assert_equal limit, @campaign.reload.initial_equipment_scarcity_limit
    end
  end

  test "player cannot change rules or see the configuration link" do
    @membership.update!(role: :player)
    get campaign_url(@campaign)
    assert_select "a[href=?]", edit_campaign_initial_equipment_rules_path(@campaign), count: 0
    get edit_campaign_initial_equipment_rules_url(@campaign)
    assert_redirected_to campaign_url(@campaign)
    save_rules(true, 3)
    assert_redirected_to campaign_url(@campaign)
    assert_not @campaign.reload.initial_equipment_extras_allowed?
  end

  test "cannot configure another campaign or change rules after preparation" do
    get edit_campaign_initial_equipment_rules_url(campaigns(:two))
    assert_response :not_found
    %i[in_progress finished].each do |status|
      @campaign.update!(status: status)
      save_rules(true, 2)
      assert_redirected_to campaign_url(@campaign)
      assert_not @campaign.reload.initial_equipment_extras_allowed?
    end
  end

  test "a página das regras usa o design system e mantém os ganchos do formulário" do
    get edit_campaign_initial_equipment_rules_url(@campaign)
    assert_select "body.ds-page.ds-campaign-rules"
    assert_select "form[data-initial-equipment-settings].ds-form[action=?]", campaign_initial_equipment_rules_path(@campaign)
    assert_select "input[type=checkbox][name='campaign[initial_equipment_extras_allowed]'][data-initial-extras-allowed]"
    assert_select "fieldset[data-initial-extras-settings] input[type=radio][data-initial-scarcity]", count: 7
    assert_select "[data-initial-equipment-summary][role=status]"
    assert_select "button[type=submit]", text: /Confirmar e continuar/
    assert_select "ol.ds-steps li[aria-current=step]", text: /Defina os extras/
  end

  private

  def save_rules(allowed, limit)
    patch campaign_initial_equipment_rules_url(@campaign), params: {
      campaign: { initial_equipment_extras_allowed: allowed, initial_equipment_scarcity_limit: limit }
    }
  end
end
