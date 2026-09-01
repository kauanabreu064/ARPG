require "test_helper"

class CampaignsControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    sign_in_as(User.take)

    get campaigns_url

    assert_response :success
  end
end
