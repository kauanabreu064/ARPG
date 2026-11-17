require "application_system_test_case"

# Jornada principal: o mestre cria a mesa e convida; o jogador entra e começa a ficha.
class CampaignJourneyTest < ApplicationSystemTestCase
  setup do
    @master = User.create!(email_address: "mestre-sistema@example.com", password: "password")
    @player = User.create!(email_address: "jogador-sistema@example.com", password: "password")
  end

  test "master creates a campaign and a player joins through the invitation and starts the sheet" do
    log_in @master.email_address
    click_on "Criar mesa", match: :first
    fill_in "Como essa história vai se chamar?", with: "Ruínas de Vidro"
    click_button "Continuar para equipamentos"

    assert_selector "h1", text: "Antes de partir."
    click_button "Confirmar e continuar"

    assert_text "Equipamentos extras definidos"
    click_button "Gerar convite"
    invitation_path = URI(find("#master-invitation-link").value).path
    campaign = Campaign.find_by!(name: "Ruínas de Vidro")

    using_session("jogador") do
      log_in @player.email_address
      visit invitation_path
      assert_selector "h1", text: "Ruínas de Vidro"
      click_button "Aceitar convite"

      assert_current_path campaign_path(campaign)
      assert campaign.campaign_memberships.player.exists?(user: @player)

      visit new_campaign_character_sheet_path(campaign)
      assert_selector "h2", text: "Quem é você?"
    end
  end

  test "advancing the creation wizard on a phone keeps the new step in view and the step markers on one row" do
    campaign = Campaign.create!(name: "Travessia", status: :character_creation)
    campaign.campaign_memberships.create!(user: @master, role: :master)
    campaign.campaign_memberships.create!(user: @player, role: :player)

    with_viewport(375, 812) do
      log_in @player.email_address
      # O bug da rolagem só acontece com a animação de troca de etapa: liga o movimento só aqui.
      with_full_motion do
        visit new_campaign_character_sheet_path(campaign)
        assert_selector "h2", text: "Quem é você?"
        # Uma única região anunciada para as Características, não uma por cartão.
        assert_selector "[data-trait-announcer][aria-live]", visible: :all, count: 1
        assert_no_selector "[data-trait-availability][aria-live]", visible: :all

        marker_rows = page.evaluate_script(<<~JS)
          new Set([...document.querySelectorAll(".creation-dots button")].map((b) => Math.round(b.getBoundingClientRect().top))).size
        JS
        assert_equal 1, marker_rows, "os marcadores de etapa quebraram em mais de uma linha"

        find("[data-next-step]").click
        assert_selector "h2", text: "O que te move?"
        # A rolagem é suave: espera o título da nova etapa entrar na tela.
        assert wait_until { page.evaluate_script(<<~JS) }, "o título da nova etapa ficou fora da tela"
          (() => { const t = [...document.querySelectorAll("h2")].find((h) => h.textContent.includes("O que te move?")).getBoundingClientRect().top; return t >= 0 && t < innerHeight; })()
        JS
      end
    end
  end
end
