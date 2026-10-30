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
    steps.forEach((step, i) => {
      const button = document.createElement("button");
      button.type = "button";
      button.textContent = (i + 1) + ". " + step.dataset.creationStep;
      button.setAttribute("aria-label", "Etapa " + (i + 1) + ": " + step.dataset.creationStep);
      button.dataset.stepTooltip = step.dataset.creationStep;
      button.onclick = () => { index = i; display(); };
      navigation.append(button);
    });
    previous.onclick = () => { index--; display(); };
    next.onclick = () => { index++; display(); };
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
