require "test_helper"

class CampaignInvitationsControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    get campaign_invitation_url("token-teste")

    assert_redirected_to new_session_path
  end

  test "player should not create invitation" do
    membership = campaign_memberships(:one)
    user = membership.user
    campaign = membership.campaign

    sign_in_as(user)

    assert_no_difference("CampaignInvitation.count") do
      post campaign_campaign_invitations_url(campaign)
    end

    assert_redirected_to campaign_url(campaign)
    assert_equal "Apenas o mestre pode gerar convites.", flash[:alert]
  end

  test "replayed invitation request creates one link but a new action can create another" do
    member = campaign_memberships(:one)
    member.update!(role: :master)
    sign_in_as(member.user)
    token = SecureRandom.uuid
    assert_difference "CampaignInvitation.count", 1 do
      2.times { post campaign_campaign_invitations_path(member.campaign), params: { request_token: token } }
    end
    assert_difference "CampaignInvitation.count", 1 do
      post campaign_campaign_invitations_path(member.campaign), params: { request_token: SecureRandom.uuid }
    end
  end

  test "master should create invitation" do
    membership = campaign_memberships(:one)
    membership.update!(role: :master)

    user = membership.user
    campaign = membership.campaign

    sign_in_as(user)

    assert_difference("CampaignInvitation.count", 1) do
      post campaign_campaign_invitations_url(campaign)
    end

    assert_redirected_to campaign_url(campaign)
    assert flash[:invitation_url].present?
  end

  test "player should accept invitation" do
    campaign = Campaign.create!(name: "Mesa Convite")
    player = users(:two)

    invitation = campaign.campaign_invitations.create!

    token = invitation.signed_id(
      purpose: :campaign_invitation
    )

    sign_in_as(player)

    assert_difference("CampaignMembership.count", 1) do
      post accept_campaign_invitation_url(token)
    end

    membership = campaign.campaign_memberships.find_by(user: player)

    assert_equal player, membership.user
    assert_equal "player", membership.role

    invitation.reload

    assert_not_nil invitation.used_at

    assert_redirected_to campaign_url(campaign)
  end

  test "used invitation should not be accepted" do
    campaign = Campaign.create!(name: "Mesa Convite Usado")
    player = users(:two)

    invitation = campaign.campaign_invitations.create!(
      used_at: Time.current
    )

    token = invitation.signed_id(
      purpose: :campaign_invitation
    )

    sign_in_as(player)

    assert_no_difference("CampaignMembership.count") do
      post accept_campaign_invitation_url(token)
    end

    assert_redirected_to campaigns_url
    assert_equal "Este convite já foi utilizado.", flash[:alert]
  end

  test "invalid invitation should be rejected" do
    user = users(:one)
    sign_in_as(user)

    get campaign_invitation_url("token-invalido")

    assert_redirected_to campaigns_url
    assert_equal "Convite inválido.", flash[:alert]
  end
  test "existing member does not consume invitation" do
    membership = campaign_memberships(:one)
    invitation = membership.campaign.campaign_invitations.create!
    token = invitation.signed_id(purpose: :campaign_invitation)
    sign_in_as(membership.user)

    assert_no_difference("CampaignMembership.count") do
      post accept_campaign_invitation_url(token)
    end

    assert_redirected_to campaign_url(membership.campaign)
    assert_equal "Você já participa desta mesa.", flash[:alert]
    assert_nil invitation.reload.used_at
  end

  test "invitation cannot be reused by another player" do
    campaign = Campaign.create!(name: "Mesa com convite de uso único")
    invitation = campaign.campaign_invitations.create!
    token = invitation.signed_id(purpose: :campaign_invitation)
    sign_in_as(users(:one))
    post accept_campaign_invitation_url(token)

    sign_in_as(users(:two))
    assert_no_difference("CampaignMembership.count") do
      post accept_campaign_invitation_url(token)
    end

    assert_redirected_to campaigns_url
    assert_equal "Este convite já foi utilizado.", flash[:alert]
    assert_not campaign.campaign_memberships.exists?(user: users(:two))
  end
end
