require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  private
    # Espera o redirecionamento do login: um `visit` logo em seguida competiria com ele.
    def log_in(email, password: "password", expect_success: true)
      visit new_session_path
      fill_in "E-mail", with: email
      fill_in "Senha", with: password
      click_button "Entrar →"
      assert_selector ".ds-account" if expect_success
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
