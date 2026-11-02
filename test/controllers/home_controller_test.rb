require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    sign_in_as(users(:one))

    get home_index_url
    assert_redirected_to campaigns_path
  end
  test "login after visiting the root reaches campaigns" do
    get root_path
    assert_redirected_to new_session_path
    post session_path, params: { email_address: users(:one).email_address, password: "password" }
    assert_redirected_to root_url
    follow_redirect!
    assert_redirected_to campaigns_path
  end
end
