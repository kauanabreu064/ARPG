require "test_helper"

class PlayerDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    user = users(:one)
    user.update!(role: :player)

    sign_in_as(user)

    get player_dashboard_url
    assert_response :success
  end
end
