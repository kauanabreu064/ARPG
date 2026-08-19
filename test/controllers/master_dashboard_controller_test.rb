require "test_helper"

class MasterDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    user = users(:one)
    user.update!(role: :master)

    sign_in_as(user)

    get master_dashboard_url
    assert_response :success
  end
end
