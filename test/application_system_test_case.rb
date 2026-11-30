require "test_helper"

# Durante uma navegação, o Chrome às vezes responde "unknown error: ... Node with given id does not
# belong to the document" em vez de "stale element reference". É o mesmo caso de elemento obsoleto,
# que o Capybara já repete sozinho; só esta mensagem é convertida, outros erros seguem iguais.
module ChromeDetachedNodeAsStale
  def error
    ex = super
    if ex.is_a?(Selenium::WebDriver::Error::UnknownError) && ex.message.include?("does not belong to the document")
      Selenium::WebDriver::Error::StaleElementReferenceError.new(ex.message)
    else
      ex
    end
  end
end
Selenium::WebDriver::Remote::Response.prepend(ChromeDetachedNodeAsStale)

# O Capybara 3.40 limpa o navegador entre testes com Storage.clearDataForOrigin(origin: "*"), e o Chrome 158
# passou a recusar "*" ("* is not a valid URL"). Os cookies são limpos em todo o navegador e o restante,
# na origem do servidor de testes, a única que os testes visitam.
module ChromeStorageClearWithoutWildcard
  private
    def execute_cdp(cmd, params = {})
      return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      types = params[:storageTypes].to_s.split(",") - [ "cookies" ]
      super("Storage.clearCookies")
      origin = Capybara.current_session.server&.base_url
      super(cmd, **params, origin: origin, storageTypes: types.join(",")) if origin && types.any?
    end
end
require "capybara/selenium/driver"
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageClearWithoutWildcard)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  # Movimento reduzido: sem a transição entre documentos (@view-transition), que no Chrome sem janela
  # às vezes cancelava o envio de formulários logo após uma navegação, e sem animações de entrada.
  setup { emulate_motion("reduce") }

  private
    # Marca a página e espera a marca sumir: o próximo `visit` não compete com o redirecionamento.
    def log_in(email, password: "password", expect_success: true)
      visit new_session_path
      page.execute_script("document.body.dataset.beforeLogin = '1'")
      fill_in "E-mail", with: email
      fill_in "Senha", with: password
      click_button "Entrar →"
      assert_no_selector "body[data-before-login]"
      assert_selector ".ds-account" if expect_success
    end

    # Os testes rodam com movimento reduzido; este bloco liga as animações só onde o comportamento depende delas.
    def with_full_motion
      emulate_motion("no-preference")
      yield
    ensure
      emulate_motion("reduce")
    end

    def emulate_motion(value)
      page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: value } ])
    end

    # Telas estreitas: o layout de celular tem regras próprias (folhas, marcadores, grades).
    def with_viewport(width, height)
      window = page.driver.browser.manage.window
      original = window.size
      window.resize_to(width, height)
      yield
    ensure
      window.resize_to(original.width, original.height)
    end

    def wait_until(timeout: Capybara.default_max_wait_time)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
      loop do
        return true if yield
        return false if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
        sleep 0.05
      end
    end

    # Retângulos dos filhos que saem da caixa do próprio elemento (tolerância de 1px).
    def overflowing_children(selector)
      page.evaluate_script(<<~JS)
        [...document.querySelectorAll(#{selector.to_json})].flatMap((box) => {
          const outer = box.getBoundingClientRect();
          return [...box.children].filter((child) => {
            const inner = child.getBoundingClientRect();
            if (!inner.width && !inner.height) return false;
            return inner.left < outer.left - 1 || inner.right > outer.right + 1 || inner.top < outer.top - 1 || inner.bottom > outer.bottom + 1;
          }).map((child) => box.getAttribute("aria-label") + " → " + child.textContent.trim());
        })
      JS
    end
end
