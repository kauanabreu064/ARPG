require "test_helper"

class PlayerDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get player_dashboard_index_url
    assert_response :success
  end
end
