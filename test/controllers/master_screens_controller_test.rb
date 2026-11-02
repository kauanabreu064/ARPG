require "test_helper"

class MasterScreensControllerTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = Campaign.create!(name: "Escudo")
    @campaign.campaign_memberships.create!(user: users(:one), role: :master)
  end

  test "master can consult rules and navigate the quick reference topics" do
    sign_in_as(users(:one))
    get campaign_master_screen_url(@campaign)
    assert_response :success
    %w[tests combat damage recovery adaptation tug-resources].each do |topic|
      assert_select "nav a[href=?]", "##{topic}"
      assert_select ".master-screen-rules section[id=?]", topic
    end
    assert_select "table", count: 2
  end

  test "player and outsider cannot access master rules" do
    sign_in_as(users(:two))
    get campaign_master_screen_url(@campaign)
    assert_response :not_found
    @campaign.campaign_memberships.create!(user: users(:two), role: :player)
    get campaign_master_screen_url(@campaign)
    assert_response :not_found
  end
end
