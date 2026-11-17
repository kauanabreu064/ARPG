require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "new player registers and returns to invitation before accepting it" do
    campaign = Campaign.create!(name: "Convite de cadastro")
    invitation = campaign.campaign_invitations.create!
    token = invitation.signed_id(purpose: :campaign_invitation)
    get campaign_invitation_path(token)
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "a[href=?]", new_registration_path
    get new_registration_path
    assert_response :success
    assert_difference [ "User.count", "Session.count" ], 1 do
      post registration_path, params: { user: { email_address: " NEW.PLAYER@example.com ", password: "strong-player-password", password_confirmation: "strong-player-password" } }
    end
    assert_redirected_to campaign_invitation_url(token)
    user = User.find_by!(email_address: "new.player@example.com")
    assert user.authenticate("strong-player-password")
    assert_nil invitation.reload.used_at
    follow_redirect!
    assert_response :success
    post accept_campaign_invitation_path(token)
    assert_redirected_to campaign_path(campaign)
    assert campaign.campaign_memberships.find_by!(user: user).player?
  end

  test "invalid registration does not create a user or expose passwords" do
    assert_no_difference [ "User.count", "Session.count" ] do
      post registration_path, params: { user: { email_address: "not-an-email", password: "short", password_confirmation: "different" } }
    end
    assert_response :unprocessable_entity
    assert_select ".registration-errors", count: 1
    assert_select "input[type=password][value]", count: 0
  end

  test "oversized email is rejected before database insertion" do
    assert_no_difference "User.count" do
      post registration_path, params: { user: { email_address: "#{'a' * 250}@example.com", password: "strong-player-password", password_confirmation: "strong-player-password" } }
    end
    assert_response :unprocessable_entity
    assert_select ".registration-errors", text: /254 caracteres/
  end

  test "existing email is rejected regardless of case" do
    assert_no_difference "User.count" do
      post registration_path, params: { user: { email_address: users(:one).email_address.upcase, password: "new-account-password", password_confirmation: "new-account-password" } }
    end
    assert_response :unprocessable_entity
    assert_select ".registration-errors", text: /Este e-mail já tem uma conta/
  end

  test "normal registration starts at campaigns and signed in users cannot replace their account" do
    post registration_path, params: { user: { email_address: "another.player@example.com", password: "strong-player-password", password_confirmation: "strong-player-password" } }
    assert_redirected_to campaigns_url
    get new_registration_path
    assert_redirected_to campaigns_path
    assert_no_difference "User.count" do
      post registration_path, params: { user: { email_address: "unexpected@example.com", password: "strong-player-password", password_confirmation: "strong-player-password" } }
    end
    assert_redirected_to campaigns_path
  end

  test "o cadastro usa o design system, mantém os campos e liga ao login" do
    get new_registration_path
    assert_select "body.ds-page.ds-auth-page"
    assert_select "body.figma-page", count: 0
    assert_select "form.ds-form[action=?]", registration_path
    assert_select "input.ds-input[type=email][name='user[email_address]'][required][maxlength='254']"
    assert_select "input.ds-input[type=password][name='user[password]'][minlength='8'][maxlength='72']"
    assert_select "input.ds-input[type=password][name='user[password_confirmation]']"
    assert_select "input.ds-btn[type=submit]"
    assert_select "a.ds-link[href=?]", new_session_path
  end
end
