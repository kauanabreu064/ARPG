class CampaignInvitation < ApplicationRecord
  belongs_to :campaign

  def accept_by(user)
    with_lock do
      if used_at.present?
        :already_used
      elsif campaign.campaign_memberships.exists?(user: user)
        :already_member
      else
        campaign.campaign_memberships.create!(user: user, role: :player)
        update!(used_at: Time.current)
        :accepted
      end
    end
  end
end
