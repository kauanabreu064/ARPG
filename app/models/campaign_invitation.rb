class CampaignInvitation < ApplicationRecord
  belongs_to :campaign

  def accept_by(user)
    campaign.with_lock do
      with_lock do
        if campaign.finished?
          :campaign_unavailable
        elsif used_at.present?
          :already_used
        elsif campaign.campaign_memberships.exists?(user: user)
          :already_member
        else
          campaign.campaign_memberships.create!(user: user, role: :player, joined_after_start: campaign.in_progress?)
          update!(used_at: Time.current)
          :accepted
        end
      end
    end
  end
end
