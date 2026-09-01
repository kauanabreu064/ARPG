require "test_helper"

class CampaignInvitationsControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    get campaign_invitations_show_url
    assert_redirected_to new_session_path
  end
end
