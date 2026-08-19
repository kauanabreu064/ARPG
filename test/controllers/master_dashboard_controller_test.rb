require "test_helper"

class MasterDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get master_dashboard_index_url
    assert_response :success
  end
end
