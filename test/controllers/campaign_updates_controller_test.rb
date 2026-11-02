require "test_helper"

class CampaignUpdatesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @member = campaign_memberships(:one)
    @campaign = @member.campaign
    sign_in_as(@member.user)
  end

  test "member receives revision only with caching disabled" do
    get campaign_updates_url(@campaign)
    assert_response :success
    assert_equal [ "version" ], response.parsed_body.keys
    assert_equal @campaign.reload.sync_version.to_s, response.parsed_body["version"]
    assert_equal "no-store", response.headers["Cache-Control"]
    get campaign_url(@campaign)
    assert_select "meta[name=campaign-sync-url][content=?]", campaign_updates_path(@campaign)
  end

  test "foreign campaign and anonymous access are rejected" do
    get campaign_updates_url(campaigns(:two))
    assert_response :not_found
    delete session_url
    get campaign_updates_url(@campaign)
    assert_redirected_to new_session_url
  end

  test "directory revision follows membership and campaign changes" do
    get directory_campaign_updates_url
    before = response.parsed_body["version"]
    @campaign.update!(name: "Novo nome")
    get directory_campaign_updates_url
    assert_not_equal before, response.parsed_body["version"]
    assert_equal [ "version" ], response.parsed_body.keys
  end
end
