function initializeCreation() {
  document.querySelectorAll("[data-creation-wizard]").forEach((form) => {
    if (form.dataset.initialized) return;
    form.dataset.initialized = "true";
    const steps = [...form.querySelectorAll("[data-creation-step]")];
    const navigation = form.querySelector("[data-step-navigation]");
    const status = form.querySelector("[data-save-status]");
    const retry = form.querySelector("[data-retry-save]");
    const previous = form.querySelector("[data-previous-step]");
    const next = form.querySelector("[data-next-step]");
    const finish = form.querySelector('button[name="complete"]');
    let index = 0, dirty = false, saving = false, timer, conflict = false;
    let revision = form.dataset.revision;
    let persisted = form.dataset.persisted === "true";
    const key = "arpg-creation:" + new URL(form.action).pathname;
    try { index = Math.min(steps.length - 1, Math.max(0, Number(sessionStorage.getItem(key)) || 0)); } catch (_) {}
    function display() {
      steps.forEach((step, i) => { step.hidden = i !== index; });
      document.body.classList.toggle("tug-active", steps[index].classList.contains("tug-step"));
      document.body.classList.toggle("investment-active", steps[index].dataset.creationStep === "Investimentos");
      document.body.dataset.creationTheme = ["identity", "purpose", "instinct", "knowledge", "practice", "tug", "investment", "equipment"][index];
      steps[index].classList.remove("step-enter");
      void steps[index].offsetWidth;
      steps[index].classList.add("step-enter");
      [...navigation.children].forEach((button, i) => {
        button.setAttribute("aria-current", i === index ? "step" : "false");
      });
      previous.hidden = index === 0;
      next.hidden = index === steps.length - 1;
      finish.hidden = index !== steps.length - 1;
      try { sessionStorage.setItem(key, index); } catch (_) {}
    }
    let changingStep = false;
    async function changeStep(target) {
      if (changingStep || target === index || target < 0 || target >= steps.length) return;
      if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
        index = target;
        display();
        return;
      }
      changingStep = true;
      const outgoing = steps[index];
      const direction = target > index ? 1 : -1;
      const oldHeight = form.getBoundingClientRect().height;
      try {
        await outgoing.animate([
          { opacity: 1, transform: "translateX(0)" },
          { opacity: 0, transform: "translateX(" + (-direction * 8) + "px)" }
        ], { duration: 130, easing: "ease-in", fill: "forwards" }).finished;
        outgoing.getAnimations().forEach((animation) => animation.cancel());
        index = target;
        display();
        const incoming = steps[index];
        incoming.classList.remove("step-enter");
        const newHeight = form.getBoundingClientRect().height;
        const heightAnimation = form.animate([
          { height: oldHeight + "px" }, { height: newHeight + "px" }
        ], { duration: 280, easing: "cubic-bezier(.22,1,.36,1)" });
        const entryAnimation = incoming.animate([
          { opacity: 0, transform: "translateX(" + (direction * 8) + "px)" },
          { opacity: 1, transform: "translateX(0)" }
        ], { duration: 280, easing: "cubic-bezier(.22,1,.36,1)" });
        await Promise.all([heightAnimation.finished, entryAnimation.finished]);
      } finally {
        changingStep = false;
      }
    }
    steps.forEach((step, i) => {
      const button = document.createElement("button");
      button.type = "button";
      button.textContent = (i + 1) + ". " + step.dataset.creationStep;
      button.setAttribute("aria-label", "Etapa " + (i + 1) + ": " + step.dataset.creationStep);
      button.dataset.stepTooltip = step.dataset.creationStep;
      button.onclick = () => changeStep(i);
      navigation.append(button);
    });
    previous.onclick = () => changeStep(index - 1);
    next.onclick = () => changeStep(index + 1);
    form.querySelector(".wizard-toolbar").hidden = false;
    form.querySelector('input[type="submit"]').hidden = true;
    async function save() {
      clearTimeout(timer);
      if (saving || !dirty || conflict) return;
      saving = true;
      dirty = false;
      status.dataset.error = "false";
      status.textContent = "Salvando…";
      retry.hidden = true;
      const data = new FormData(form);
      data.delete("complete");
      data.set("_method", persisted ? "patch" : "post");
      data.set("draft_revision", revision);
      try {
        const response = await fetch(form.action, {
          method: "POST", body: data, headers: { Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content }, credentials: "same-origin"
        });
        if (response.redirected) throw new Error("A sessão ou a fase da ficha mudou. Recarregue a página.");
        if (!response.headers.get("content-type")?.includes("application/json")) {
          throw new Error("A sessão expirou ou a página ficou desatualizada. Recarregue para continuar.");
        }
        const result = await response.json();
        if (!response.ok) {
          conflict = response.status === 409;
          throw new Error((result.errors || ["Não foi possível salvar."]).join(" "));
        }
        persisted = true;
        revision = result.revision;
        // IDs associate subsequent edits with the purposes created by the first save.
        const availablePurposes = [...result.purposes];
        form.querySelectorAll('textarea[name*="[personal_purposes_attributes]"]').forEach((field) => {
          const purposeIndex = availablePurposes.findIndex((item) => item.description === data.get(field.name));
          const purpose = purposeIndex < 0 ? null : availablePurposes.splice(purposeIndex, 1)[0];
          if (!purpose?.id) return;
          const name = field.name.replace("[description]", "[id]");
          let input = [...form.querySelectorAll('input[type="hidden"]')].find((item) => item.name === name);
          if (!input) { input = document.createElement("input"); input.type = "hidden"; input.name = name; field.after(input); }
          input.value = purpose.id;
        });
        const balance = form.querySelector("[data-xp-balance]");
        if (balance) balance.textContent = "Saldo salvo: " + result.balance + " XP.";
        status.textContent = dirty ? "Alterações pendentes…" : "Salvo.";
      } catch (error) {
        dirty = true;
        status.dataset.error = "true";
        status.textContent = "Não salvo: " + error.message;
        retry.hidden = conflict;
        saving = false;
        return;
      }
      saving = false;
      if (dirty) save();
    }
    form.addEventListener("input", () => {
      dirty = true;
      status.textContent = "Alterações pendentes…";
      clearTimeout(timer);
      timer = setTimeout(save, 700);
    });
    form.addEventListener("change", () => { dirty = true; clearTimeout(timer); timer = setTimeout(save, 200); });
    retry.onclick = save;
    form.addEventListener("submit", (event) => {
      if (saving || dirty || conflict) {
        event.preventDefault();
        status.textContent = "Aguarde o salvamento antes de concluir. Corrija os erros indicados, se houver.";
        save();
      } else if (persisted) {
        let method = form.querySelector('input[name="_method"]');
        if (!method) { method = document.createElement("input"); method.type = "hidden"; method.name = "_method"; form.append(method); }
        method.value = "patch";
        form.querySelector('input[name="authenticity_token"]').value = document.querySelector('meta[name="csrf-token"]').content;
      }
    });
    window.addEventListener("beforeunload", (event) => {
      if (dirty || saving) { event.preventDefault(); event.returnValue = ""; }
    });
    const referenceOverlay = document.createElement("div");
    referenceOverlay.className = "instinct-overlay";
    referenceOverlay.hidden = true;
    referenceOverlay.innerHTML = '<div class="instinct-dialog" role="dialog" aria-modal="true" aria-label="Referência da aptidão"><button type="button" class="reference-close" aria-label="Fechar descrição">×</button><div class="reference-content"></div></div>';
    document.body.append(referenceOverlay);
    let referenceTimer, referenceTrigger, closeTimer;
    function closeReference() {
      clearTimeout(referenceTimer);
      referenceOverlay.classList.add("reference-closing");
      document.body.classList.remove("reference-open");
      closeTimer = setTimeout(() => {
        referenceOverlay.hidden = true;
        referenceOverlay.classList.remove("reference-closing");
      }, window.matchMedia("(prefers-reduced-motion: reduce)").matches ? 0 : 160);
    }
    function showReference(reference, keyboard = false) {
      clearTimeout(referenceTimer);
      clearTimeout(closeTimer);
      referenceOverlay.classList.remove("reference-closing");
      referenceTrigger = reference.querySelector("summary");
      referenceOverlay.querySelector(".reference-content").innerHTML = reference.querySelector(".instinct-popover").innerHTML;
      const content = referenceOverlay.querySelector(".reference-content");
      const category = reference.closest("[data-creation-step]").dataset.creationStep;
      const eyebrow = document.createElement("div");
      eyebrow.className = "reference-category";
      eyebrow.textContent = category + " · Referência do livro";
      content.prepend(eyebrow);
      const currentLevel = reference.closest(".instinct-card").querySelector("[data-instinct-value]").value;
      content.querySelectorAll("[data-reference-level]").forEach((row) => {
        if (row.dataset.referenceLevel === currentLevel) {
          row.classList.add("reference-current");
          const badge = document.createElement("span");
          badge.className = "reference-current-label";
          badge.textContent = "Seu nível";
          row.append(badge);
        }
      });
      referenceOverlay.hidden = false;
      document.body.classList.add("reference-open");
      if (keyboard) referenceOverlay.querySelector("button").focus();
    }
    referenceOverlay.querySelector(".reference-close").onclick = () => { closeReference(); referenceTrigger?.focus(); };
    referenceOverlay.addEventListener("pointerenter", () => clearTimeout(referenceTimer));
    referenceOverlay.addEventListener("click", (event) => { if (event.target === referenceOverlay) closeReference(); });

    referenceOverlay.addEventListener("keydown", (event) => {
      if (event.key === "Tab") { event.preventDefault(); referenceOverlay.querySelector("button").focus(); }
    });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && !referenceOverlay.hidden) { closeReference(); referenceTrigger?.focus(); }
    });
    form.querySelectorAll(".instinct-reference").forEach((reference) => {
      const trigger = reference.querySelector("summary");
      trigger.addEventListener("pointerenter", (event) => {
        if (event.pointerType === "mouse") { referenceTimer = setTimeout(() => showReference(reference), 200); }
      });
      trigger.addEventListener("pointerleave", () => {
        clearTimeout(referenceTimer);
      });
      trigger.addEventListener("click", (event) => { event.preventDefault(); showReference(reference, true); });
    });
    const fieldHelp = {
      name: "Como seu personagem se chama? Informe o nome pelo qual ele será conhecido na mesa.",
      age: "Informe a idade do personagem em anos. Considere a geração escolhida ao construir sua história.",
      generation: "Escolha a relação do personagem com o Colapso: Pré-Colapso, Colapso ou Pós-Colapso. Essa escolha situa sua história no mundo da campanha.",
      significant_event: "Descreva um acontecimento que marcou a vida do personagem. Ele compõe suas Origens e ajuda a explicar como ele vê o mundo.",
      occupation: "O que seu personagem faz ou fazia? Registre sua ocupação, que também compõe suas Origens.",
      determination_level: "Defina o nível inicial de Determinação. Determinação e Assimilação devem somar 10; os pontos atuais são definidos ao concluir a ficha.",
      assimilation_level: "Defina o nível inicial de Assimilação. Ele e a Determinação compõem o Cabo de Guerra e devem somar 10.",
      initial_equipment_package: "Escolha o pacote de equipamentos iniciais. Abra a consulta dos pacotes para conferir os itens antes de escolher.",
      initial_artifact_key: "Um artefato é uma alternativa aos extras comuns. A escolha depende da autorização do mestre e do limite de Escassez.",
      keen_sense: "Se escolheu Sentido Aguçado, indique a qual sentido a Característica se aplica."
    };
    const instinctNames = ["influence", "perception", "potency", "reaction", "resolution", "sagacity"];
    form.querySelectorAll("input:not([type=hidden]):not([type=submit]), select, textarea").forEach((field, helpIndex) => {
      const name = field.name;
      if (name.includes("[characteristic_keys]") || field.hasAttribute("data-sense-choice")) return;
      const attribute = name.match(/^character_sheet\[([^\]]+)\]$/)?.[1];
      let explanation = fieldHelp[attribute];
      if (instinctNames.includes(attribute)) explanation = "Distribua de 1 a 3 pontos neste Instinto. Os seis Instintos devem somar 9. Consulte o nome do Instinto para ver sua descrição no livro.";
      if (name.includes("[personal_purposes_attributes]") && name.endsWith("[description]")) explanation = "Escreva algo que o personagem deseja alcançar. Os dois propósitos são pessoais: eles expressam suas motivações, além dos objetivos do grupo.";
      if (name.includes("[initial_aptitude_upgrades]")) explanation = "Informe quantos níveis adicionais deseja comprar. Cada aumento custa duas vezes o novo nível e compartilha os 7 XP iniciais com as Características.";
      if (name.includes("[characteristic_keys]")) explanation = "Selecione esta Característica se ela fizer parte do personagem. Confira o custo e os requisitos indicados; ela usa o mesmo orçamento das melhorias.";
      if (name.includes("[initial_extra_equipment_keys]")) explanation = "Escolha um item extra autorizado pelo mestre. Cópias repetidas contam separadamente; escolha Nenhum para retirar este item.";
      if (!explanation && attribute && ["biology", "erudition", "engineering", "geography", "medicine", "security", "weapons", "athletics", "expression", "stealth", "manufacturing", "survival"].includes(attribute)) explanation = "Distribua os pontos básicos de Conhecimentos e Práticas: são 7 pontos ao todo entre as duas categorias, com até 2 por aptidão. Melhorias com XP ficam na etapa de investimentos.";
      if (!explanation) return;
      const help = document.createElement("p");
      help.id = "creation-field-help-" + helpIndex;
      help.className = "creation-field-help";
      help.textContent = explanation;
      help.hidden = true;
      field.after(help);
      field.setAttribute("aria-describedby", [field.getAttribute("aria-describedby"), help.id].filter(Boolean).join(" "));
      field.addEventListener("focus", () => { help.hidden = false; });
      field.addEventListener("click", () => { help.hidden = false; });
      field.addEventListener("blur", () => { help.hidden = true; });
    });
    function refreshInstincts() {
      const fields = [...form.querySelectorAll("[data-instinct-value]:not([data-aptitude-value])")];
      const total = fields.reduce((sum, field) => sum + Number(field.value || 0), 0);
      const counter = form.querySelector("[data-instinct-remaining]");
      const remaining = 9 - total;
      if (counter.textContent !== String(remaining)) {
        counter.textContent = String(remaining);
        counter.classList.remove("points-change");
        void counter.offsetWidth;
        counter.classList.add("points-change");
      }
      counter.classList.toggle("points-exceeded", remaining < 0);
      const aptitudeFields = [...form.querySelectorAll("[data-aptitude-value]")];
      const aptitudeRemaining = 7 - aptitudeFields.reduce((sum, field) => sum + Number(field.value || 0), 0);
      form.querySelectorAll("[data-aptitude-remaining]").forEach((count) => {
        if (count.textContent !== String(aptitudeRemaining)) {
          count.textContent = String(aptitudeRemaining);
          count.classList.remove("points-change");
          void count.offsetWidth;
          count.classList.add("points-change");
        }
        count.classList.toggle("points-exceeded", aptitudeRemaining < 0);
      });
      [...fields, ...aptitudeFields].forEach((field) => {
        const card = field.closest(".instinct-card");
        card.querySelectorAll("[data-instinct-level]").forEach((button) => {
          const selected = Number(button.dataset.instinctLevel) <= Number(field.value);
          button.classList.toggle("filled", selected);
          button.dataset.distance = Math.max(0, Number(button.dataset.instinctLevel) - Number(field.value));
          button.setAttribute("aria-pressed", String(Number(button.dataset.instinctLevel) === Number(field.value)));
        });
      });
    }
    form.querySelectorAll("[data-instinct-level]").forEach((button) => {
      button.onclick = () => {
        const field = button.closest(".instinct-card").querySelector("[data-instinct-value]");
        field.value = field.hasAttribute("data-aptitude-value") && field.value === button.dataset.instinctLevel ? "0" : button.dataset.instinctLevel;
        field.dispatchEvent(new Event("input", { bubbles: true }));
      };
    });
    form.addEventListener("input", refreshInstincts);
    form.querySelectorAll("[data-sense-choice]").forEach((choice) => {
      choice.addEventListener("change", () => {
        form.querySelectorAll("[data-sense-choice]").forEach((other) => {
          if (other !== choice) other.checked = false;
        });
        form.querySelector("[data-sense-selected]").checked = choice.checked;
        form.querySelector("[data-chosen-sense]").value = choice.checked ? choice.dataset.senseChoice : "";
      });
    });
    const floatingXP = document.createElement("div");
    floatingXP.className = "floating-xp";
    floatingXP.hidden = true;
    floatingXP.setAttribute("aria-label", "XP disponíveis");
    floatingXP.innerHTML = '<span>XP disponíveis</span><strong data-floating-xp></strong>';
    document.body.append(floatingXP);
    const walletObserver = new IntersectionObserver(([entry]) => {
      floatingXP.hidden = entry.isIntersecting;
    }, { threshold: 0 });
    walletObserver.observe(form.querySelector(".investment-wallet"));
    function refreshInvestments() {
      let spent = 0;
      form.querySelectorAll("[data-investment-card]").forEach((card) => {
        const attribute = card.dataset.investmentCard;
        const base = Number(form.querySelector('[name="character_sheet[' + attribute + ']"]').value || 0);
        const input = card.querySelector("[data-investment-upgrade]");
        const count = Number(input.value || 0);
        let cost = 0;
        for (let step = 1; step <= Math.min(count, 5); step++) cost += 2 * (base + step);
        spent += cost;
        card.querySelector("[data-investment-base]").textContent = base;
        card.querySelector("[data-investment-final]").textContent = base + count;
        card.querySelector("[data-investment-cost]").textContent = "Investido: " + cost + " XP";
        card.querySelector("[data-investment-next]").textContent = base + count >= 5 ? "Nível máximo" : "Próximo: " + (2 * (base + count + 1)) + " XP";
        input.max = Math.max(0, 5 - base);
        card.classList.toggle("investment-selected", count > 0);
      });
      form.querySelectorAll("[data-characteristic-cost]:checked").forEach((field) => { spent += Number(field.dataset.characteristicCost); });
      const balance = form.querySelector("[data-investment-balance]");
      balance.textContent = 7 - spent;
      balance.classList.toggle("points-exceeded", spent > 7);
      floatingXP.querySelector("[data-floating-xp]").textContent = 7 - spent;
      floatingXP.classList.toggle("points-exceeded", spent > 7);
      form.querySelectorAll("[data-trait-requirements]").forEach((card) => {
        const actual = {};
        card.querySelectorAll("[data-requirement-attribute]").forEach((requirement) => {
          const attribute = requirement.dataset.requirementAttribute;
          const base = form.querySelector('[name="character_sheet[' + attribute + ']"]');
          const upgrades = form.querySelector('[data-investment-upgrade="' + attribute + '"]');
          const value = Number(base?.value || 0) + Number(upgrades?.value || 0) + Number(requirement.dataset.requirementBonus || 0);
          actual[attribute] = value;
          const met = value >= Number(requirement.dataset.requirementMinimum);
          requirement.classList.toggle("requirement-met", met);
          requirement.classList.toggle("requirement-missing", !met);
          requirement.querySelector("[data-requirement-icon]").textContent = met ? "✓" : "✕";
          requirement.querySelector("[data-requirement-current]").textContent = "(atual: " + value + ")";
        });
        const eligible = JSON.parse(card.dataset.traitRequirements).some((alternative) =>
          Object.entries(alternative).every(([attribute, minimum]) => actual[attribute] >= minimum)
        );
        const selected = card.querySelector("input[type=checkbox]").checked;
        const affordable = selected || Number(card.dataset.traitCost) <= 7 - spent;
        card.classList.toggle("trait-missing-requirement", !eligible);

        card.classList.toggle("trait-available", eligible);
        card.querySelector("[data-trait-availability]").textContent = !eligible ? "Requisitos não atendidos" : !affordable ? "XP insuficiente" : selected ? "Selecionada" : "Disponível";
      });
    }
    form.addEventListener("input", refreshInvestments);
    form.addEventListener("change", refreshInvestments);
    refreshInvestments();
    const packageSelect = form.querySelector('[name="character_sheet[initial_equipment_package]"]');
    function refreshPackages() {
      form.querySelectorAll("[data-package-card]").forEach((card) => {
        const selected = card.dataset.packageCard === packageSelect.value;
        card.classList.toggle("equipment-selected", selected);
        const button = card.querySelector("[data-choose-package]");
        button.setAttribute("aria-pressed", String(selected));
        button.textContent = selected ? "✓ Pacote escolhido" : "Escolher pacote";
      });
    }
    form.querySelector(".equipment-package-fallback").hidden = true;
    form.querySelectorAll("[data-choose-package]").forEach((button) => {
      button.onclick = () => {
        packageSelect.value = button.dataset.choosePackage;
        packageSelect.dispatchEvent(new Event("input", { bubbles: true }));
      };
    });
    packageSelect.addEventListener("input", refreshPackages);
    refreshPackages();
    const tugSlider = form.querySelector("[data-tug-balance]");
    const determinationField = form.querySelector('[name="character_sheet[determination_level]"]');
    const assimilationField = form.querySelector('[name="character_sheet[assimilation_level]"]');
    function refreshTug() {
      const determination = Number(determinationField.value);
      const assimilation = Number(assimilationField.value);
      form.querySelector("[data-determination-display]").textContent = determination;
      form.querySelector("[data-assimilation-display]").textContent = assimilation;
      tugSlider.value = determination;
      const redStrength = determination / 10;
      const blueStrength = assimilation / 10;
      const balanceStrength = 1 - Math.abs(determination - assimilation) / 10;
      document.body.style.setProperty("--tug-red-alpha", (0.12 + redStrength * 0.48).toFixed(3));
      document.body.style.setProperty("--tug-blue-alpha", (0.12 + blueStrength * 0.48).toFixed(3));
      document.body.style.setProperty("--tug-purple-alpha", (0.1 + balanceStrength * 0.5).toFixed(3));
      document.body.style.setProperty("--tug-red-reach", (25 + redStrength * 60) + "%");
      document.body.style.setProperty("--tug-blue-reach", (25 + blueStrength * 60) + "%");
      document.body.style.setProperty("--tug-boundary", (determination * 10) + "%");
      tugSlider.setAttribute("aria-valuetext", "Determinação " + determination + ", Assimilação " + assimilation);
      form.querySelectorAll("[data-tug-cell]").forEach((cell) => {
        cell.classList.toggle("red-filled", Number(cell.dataset.tugCell) < determination);
        cell.classList.toggle("blue-filled", Number(cell.dataset.tugCell) >= determination);
      });
    }
    tugSlider.addEventListener("input", () => {
      determinationField.value = tugSlider.value;
      assimilationField.value = 10 - Number(tugSlider.value);
      determinationField.dispatchEvent(new Event("input", { bubbles: true }));
      refreshTug();
    });
    refreshTug();
    refreshInstincts();
    display();
  });
}
document.addEventListener("DOMContentLoaded", initializeCreation);
initializeCreation();

document.querySelectorAll("[data-directory-sort]").forEach((select) => {
  select.addEventListener("change", () => select.form.requestSubmit());
});

document.querySelectorAll(".account-menu").forEach((menu) => {
  document.addEventListener("click", (event) => {
    if (!menu.contains(event.target)) menu.open = false;
  });
  menu.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      menu.open = false;
      menu.querySelector("summary").focus();
    }
  });
});

if (document.body.classList.contains("directory-page")) {
  document.body.dataset.directoryArt = "hero";
}


const historyDialog = document.querySelector("[data-sheet-history-dialog]");
if (historyDialog) {
  const content = historyDialog.querySelector("[data-sheet-history-content]");
  const opener = document.querySelector("[data-sheet-history-open]");
  let request;
  async function loadHistory(url) {
    request?.abort();
    request = new AbortController();
    content.setAttribute("aria-busy", "true");
    content.textContent = "Carregando histórico…";
    try {
      const response = await fetch(url, { signal: request.signal, headers: { "Accept": "text/html" } });
      if (!response.ok || response.redirected) throw new Error("history");
      const page = new DOMParser().parseFromString(await response.text(), "text/html");
      content.innerHTML = page.body.innerHTML;
      content.scrollTop = 0;
    } catch (error) {
      if (error.name !== "AbortError") content.textContent = "Não foi possível carregar o histórico. Feche e tente novamente.";
    } finally { content.removeAttribute("aria-busy"); }
  }
  opener.addEventListener("click", (event) => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    historyDialog.showModal();
    loadHistory(opener.href);
  });
  content.addEventListener("click", (event) => {
    const link = event.target.closest("a");
    if (!link || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    const url = new URL(link.href);
    if (url.origin === location.origin && url.pathname === location.pathname) {
      event.preventDefault();
      historyDialog.close();
      return;
    }
    if (url.origin === location.origin && url.pathname.startsWith(new URL(opener.href).pathname)) {
      event.preventDefault();
      loadHistory(url.href);
    }
  });
  historyDialog.querySelector("[data-sheet-history-close]").addEventListener("click", () => historyDialog.close());
  historyDialog.addEventListener("click", (event) => { if (event.target === historyDialog) historyDialog.close(); });
  historyDialog.addEventListener("close", () => { request?.abort(); opener.focus(); });
}


// Delegation also supports aptitude names inside a historical version.
document.addEventListener("click", (event) => {
  const trigger = event.target.closest("[data-sheet-aptitude-reference]");
  if (!trigger) return;
  const reference = JSON.parse(trigger.dataset.sheetAptitudeReference);
  const dialog = document.createElement("dialog");
  dialog.className = "instinct-dialog sheet-aptitude-dialog";
  dialog.setAttribute("aria-label", reference.name);
  const close = document.createElement("button");
  close.type = "button"; close.className = "reference-close";
  close.textContent = "×"; close.setAttribute("aria-label", "Fechar descrição");
  dialog.append(close);
  const title = document.createElement("h3"); title.textContent = reference.name; dialog.append(title);
  const description = document.createElement("p"); description.textContent = reference.description; dialog.append(description);
  const scale = document.createElement("ol"); scale.className = "instinct-scale";
  reference.levels.forEach((label, index) => {
    const level = reference.instinct ? index + 1 : index;
    const row = document.createElement("li");
    if (level === reference.current) row.classList.add("reference-current");
    const marks = document.createElement("div"); marks.className = "reference-squares" + (reference.instinct ? "" : " aptitude-diamonds"); marks.setAttribute("aria-hidden", "true");
    for (let point = 0; point < 5; point++) { const mark = document.createElement("span"); if (point < level) mark.className = "filled"; marks.append(mark); }
    const name = document.createElement("strong"); name.textContent = level + " · " + label;
    row.append(marks, name);
    if (reference.explanations) { const text = document.createElement("p"); text.textContent = reference.explanations[index]; row.append(text); }
    scale.append(row);
  });
  dialog.append(scale);
  const source = document.createElement("small"); source.textContent = "Assimilação RPG · página " + reference.page; dialog.append(source);
  (trigger.closest("dialog") || document.body).append(dialog);
  close.addEventListener("click", () => dialog.close());
  dialog.addEventListener("click", (e) => { if (e.target === dialog) dialog.close(); });
  dialog.addEventListener("close", () => { dialog.remove(); trigger.focus(); });
  dialog.showModal();
});
