require "test_helper"

class CampaignDirectoryTest < ActionDispatch::IntegrationTest
  test "directory filters by own role and name without showing other campaigns" do
    sign_in_as(users(:one))
    master = Campaign.create!(name: "Horizonte")
    player = Campaign.create!(name: "Estação")
    hidden = Campaign.create!(name: "Mesa privada")
    master.campaign_memberships.create!(user: users(:one), role: :master)
    player.campaign_memberships.create!(user: users(:one), role: :player)
    hidden.campaign_memberships.create!(user: users(:two), role: :master)
    get campaigns_url(role: "master", q: "Horizonte")
    assert_response :success
    assert_select ".campaign-card h2", text: "Horizonte"
    assert_select ".campaign-card h2", text: "Estação", count: 0
    assert_select ".campaign-card h2", text: "Mesa privada", count: 0
    get campaigns_url(role: "player", q: "Estação")
    assert_select ".campaign-card h2", text: "Estação"
    get campaigns_url(q: "Mesa privada")
    assert_select ".campaign-card", count: 0
  end
end
