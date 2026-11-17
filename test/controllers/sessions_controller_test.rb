require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with valid credentials" do
    post session_url, params: {
      email_address: @user.email_address,
      password: "password"
    }

    assert_redirected_to campaigns_url
  end

  test "create with invalid credentials" do
    post session_path, params: {
      email_address: @user.email_address,
      password: "wrong"
    }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as(User.take)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end

  test "o login usa o design system e mantém os campos e links do fluxo" do
    get new_session_path
    assert_select "body.ds-page.ds-auth-page"
    assert_select "body.figma-page", count: 0
    assert_select "form[action=?][method=post]", session_path
    assert_select "input.ds-input[type=email][name=email_address][required][autocomplete=username]"
    assert_select "input.ds-input[type=password][name=password][maxlength='72'][autocomplete='current-password']"
    assert_select "input.ds-btn[type=submit][value=?]", "Entrar →"
    assert_select "a.ds-link[href=?]", new_password_path
    assert_select "a.ds-link[href=?]", new_registration_path
    assert_select ".sheet-toasts", count: 0
  end

  test "login inválido mostra o erro dentro do formulário, uma única vez" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }
    follow_redirect!
    assert_select "form.ds-form"
    assert_select "p.ds-alert.ds-alert--error[role=alert]", text: "Confira seu e-mail e sua senha e tente novamente.", count: 1
    assert_select ".sheet-toast", count: 0
  end

  test "outras páginas continuam com os avisos flutuantes" do
    sign_in_as(@user)
    get campaigns_path
    assert_select ".sheet-toasts"
  end
end
