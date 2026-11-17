require "test_helper"

class PasswordChangesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.update!(password: "senha-atual-1", password_confirmation: "senha-atual-1")
    sign_in_as(@user)
  end

  test "requires authentication" do
    delete session_path
    get edit_password_change_path
    assert_redirected_to new_session_path
  end

  test "shows the page and the account menu link" do
    get edit_password_change_path
    assert_response :success
    assert_select "form[action=?]", password_change_path
    assert_select "input[type=password][name=current_password]"
    get campaigns_path
    assert_select ".ds-account__menu a[href=?]", edit_password_change_path, text: "Alterar senha"
    assert_select ".ds-account__menu form button, .ds-account__menu form input", minimum: 1
  end

  test "changes the password and ends other sessions only" do
    other = @user.sessions.create!
    patch password_change_path, params: { current_password: "senha-atual-1", password: "nova-senha-2", password_confirmation: "nova-senha-2" }
    assert_redirected_to campaigns_path
    assert @user.reload.authenticate("nova-senha-2")
    assert_not Session.exists?(other.id)
    assert Session.exists?(Current.session.id)
  end

  test "rejects a wrong current password" do
    patch password_change_path, params: { current_password: "errada", password: "nova-senha-2", password_confirmation: "nova-senha-2" }
    assert_response :unprocessable_entity
    assert_select ".ds-alert", text: "A senha atual não confere."
    assert @user.reload.authenticate("senha-atual-1")
  end

  test "rejects mismatched, short and unchanged new passwords" do
    {
      { password: "nova-senha-2", password_confirmation: "outra-coisa-3" } => "As duas senhas novas precisam ser iguais.",
      { password: "curta", password_confirmation: "curta" } => "Use uma senha com pelo menos 8 caracteres.",
      { password: "senha-atual-1", password_confirmation: "senha-atual-1" } => "Escolha uma senha diferente da atual."
    }.each do |params, message|
      patch password_change_path, params: { current_password: "senha-atual-1" }.merge(params)
      assert_response :unprocessable_entity
      assert_select ".ds-alert", text: message
    end
    assert @user.reload.authenticate("senha-atual-1")
  end
end
