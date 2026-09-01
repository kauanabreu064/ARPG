require "test_helper"

class CampaignsControllerTest < ActionDispatch::IntegrationTest
  test "should create campaign" do
    user = User.take
    sign_in_as(user)

    assert_difference(
      [ "Campaign.count", "CampaignMembership.count" ],
      1
    ) do
      post campaigns_url, params: {
        campaign: {
          name: "Mesa Teste"
        }
      }
      campaign = Campaign.last
      membership = campaign.campaign_memberships.find_by(user: user)

      assert_equal user, membership.user
      assert_equal "master", membership.role
    end

    assert_no_difference("Campaign.count") do
      post campaigns_url, params: {
        campaign: {
          name: ""
        }
      }

      assert_response :unprocessable_entity
    end
  end
end
