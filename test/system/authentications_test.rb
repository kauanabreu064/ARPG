require "application_system_test_case"

class AuthenticationsTest < ApplicationSystemTestCase
  test "wrong password keeps the visitor on the login page with an explanation" do
    log_in users(:one).email_address, password: "senha-errada", expect_success: false

    assert_current_path new_session_path
    assert_text "Confira seu e-mail e sua senha e tente novamente."
  end

  test "signing in opens the campaign directory" do
    log_in users(:one).email_address

    assert_current_path campaigns_path
    assert_selector "h1", text: "Minhas mesas"
    assert_text "1 mesa no seu espaço"
  end

  test "visitors are sent to the login page" do
    visit campaigns_path

    assert_current_path new_session_path
  end
end
