require "test_helper"

class CampaignInvitationTest < ActiveSupport::TestCase
  setup do
    @campaign = Campaign.create!(name: "Mesa de convites")
    @invitation = @campaign.campaign_invitations.create!
  end

  test "accepts an invitation and creates a player membership" do
    assert_difference("CampaignMembership.count", 1) do
      assert_equal :accepted, @invitation.accept_by(users(:one))
    end

    assert @campaign.campaign_memberships.find_by!(user: users(:one)).player?
    assert_not_nil @invitation.reload.used_at
  end

  test "reloads a stale invitation before accepting it" do
    stale_invitation = CampaignInvitation.find(@invitation.id)
    assert_equal :accepted, @invitation.accept_by(users(:one))

    assert_no_difference("CampaignMembership.count") do
      assert_equal :already_used, stale_invitation.accept_by(users(:two))
    end

    assert_not @campaign.campaign_memberships.exists?(user: users(:two))
  end

  test "existing members do not consume an unused invitation" do
    @campaign.campaign_memberships.create!(user: users(:one), role: :master)

    assert_no_difference("CampaignMembership.count") do
      assert_equal :already_member, @invitation.accept_by(users(:one))
    end

    assert_nil @invitation.reload.used_at
    assert_equal :accepted, @invitation.accept_by(users(:two))
  end

  test "rolls back membership when consuming the invitation fails" do
    # A database constraint rejects this update after the membership was inserted.
    @invitation.define_singleton_method(:update!) do |**attributes|
      update_columns(**attributes, campaign_id: nil)
    end

    assert_no_difference("CampaignMembership.count") do
      assert_raises(ActiveRecord::NotNullViolation) do
        @invitation.accept_by(users(:one))
      end
    end

    assert_nil @invitation.reload.used_at
  end
  test "invitation created before start marks new membership as late when accepted during play" do
    @campaign.in_progress!
    assert_equal :accepted, @invitation.accept_by(users(:one))
    assert @campaign.campaign_memberships.find_by!(user: users(:one)).joined_after_start?
  end

  test "finished campaign does not consume invitation or create membership" do
    @campaign.finished!
    assert_no_difference("CampaignMembership.count") do
      assert_equal :campaign_unavailable, @invitation.accept_by(users(:one))
    end
    assert_nil @invitation.reload.used_at
  end
end
