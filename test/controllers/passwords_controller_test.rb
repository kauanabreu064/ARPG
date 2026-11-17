require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }

  test "personal deployment does not enqueue recovery mail when disabled" do
    previous = ENV["PASSWORD_RECOVERY_ENABLED"]
    ENV["PASSWORD_RECOVERY_ENABLED"] = "false"
    get new_password_path
    assert_redirected_to new_session_path
    assert_enqueued_emails 0 do
      post passwords_path, params: { email_address: @user.email_address }
    end
    assert_redirected_to new_session_path
  ensure
    previous.nil? ? ENV.delete("PASSWORD_RECOVERY_ENABLED") : ENV["PASSWORD_RECOVERY_ENABLED"] = previous
  end

  test "new" do
    get new_password_path
    assert_response :success
  end

  test "create" do
    post passwords_path, params: { email_address: @user.email_address }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "enviaremos um link"
  end

  test "create for an unknown user redirects but sends no mail" do
    post passwords_path, params: { email_address: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "enviaremos um link"
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_notice "link de recuperação é inválido"
  end

  test "update" do
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "new-password", password_confirmation: "new-password" }
      assert_redirected_to new_session_path
    end

    follow_redirect!
    assert_notice "Sua senha foi atualizada"
  end

  test "update with non matching passwords" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "no", password_confirmation: "match" }
      assert_redirected_to edit_password_path(token)
    end

    follow_redirect!
    assert_notice "Confira se as duas senhas são iguais"
  end

  test "reset rejects blank short and unconfirmed passwords without ending sessions" do
    active_session = @user.sessions.create!
    token = @user.password_reset_token
    [ { password: "", password_confirmation: "" },
      { password: "short", password_confirmation: "short" },
      { password: "new-password" } ].each do |values|
      assert_no_changes -> { @user.reload.password_digest } do
        put password_path(token), params: values
        assert_redirected_to edit_password_path(token)
      end
      assert Session.exists?(active_session.id)
    end
  end

  test "disabled recovery also blocks issued reset links" do
    previous = ENV["PASSWORD_RECOVERY_ENABLED"]
    ENV["PASSWORD_RECOVERY_ENABLED"] = "false"
    token = @user.password_reset_token
    get edit_password_path(token)
    assert_redirected_to new_session_path
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "new-password", password_confirmation: "new-password" }
      assert_redirected_to new_session_path
    end
  ensure
    previous.nil? ? ENV.delete("PASSWORD_RECOVERY_ENABLED") : ENV["PASSWORD_RECOVERY_ENABLED"] = previous
  end

  test "recovery email provides Portuguese instructions and a reset link" do
    mail = PasswordsMailer.reset(@user)
    assert_equal "Recupere seu acesso — Assimilação", mail.subject
    assert_includes mail.text_part.body.decoded, "Este link expira em 15 minutos."
    assert_includes mail.html_part.body.decoded, "Definir nova senha"
    token = mail.text_part.body.decoded.match(%r{/passwords/([^/]+)/edit})[1]
    assert_equal @user, User.find_by_password_reset_token!(token)
  end

  private
    def assert_notice(text)
      assert_select "[role=status], [role=alert]", /#{text}/
    end

  test "as telas de recuperação usam o design system e se ligam ao login" do
    get new_password_path
    assert_select "body.ds-page.ds-auth-page"
    assert_select "form.ds-form[action=?]", passwords_path
    assert_select "input.ds-input[type=email][name=email_address][required]"
    assert_select "button.ds-btn[type=submit]"
    assert_select "a.ds-link[href=?]", new_session_path
    get edit_password_path(@user.password_reset_token)
    assert_select "form.ds-form input.ds-input[type=password][name=password][minlength='8']"
    assert_select "input.ds-input[type=password][name=password_confirmation]"
    assert_select "a.ds-link[href=?]", new_session_path
  end

  test "o e-mail de recuperação tem identidade própria e mantém o link e o aviso de validade" do
    mail = PasswordsMailer.reset(@user)
    html = mail.html_part.body.decoded
    assert_includes html, "#0d0c0b"
    assert_includes html, "Definir nova senha"
    assert_includes html, "Este link expira em 15 minutos."
    assert_match(%r{href="[^"]*/passwords/[^/]+/edit"}, html)
  end
end
