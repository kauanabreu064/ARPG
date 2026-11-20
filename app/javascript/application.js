import "./campaign_sync";
import "./camp_dialogs";
import "./list_filter";
import "./portrait_crop";
import "./submission_guard";
import "./mutation_card_motion";
import "./mutation_card_living";
import "./experience_shop";
import "./sheet_visuals";
import "./sheet_veins";
import "./sheet_tug_living";
import "./sheet_session_bar";
import "./sheet_chapters";
import "./sheet_a";
import "./aptitude_panel";
import "./sheet_motion";
import "./card_viewer";
import "./resource_dialog";
import "./sheet_toast";
import { campSkeletonHtml, historySkeletonHtml, errorHtml, readReserves, diffReserves, flashReserves } from "./camp_motion";
import { matchDraftPurposes } from "./draft_purposes";
import { traitAnnouncement } from "./trait_announcement";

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
    // Depois de uma conclusão recusada, a página vive na URL do PATCH. Um reload (inclusive o da
    // sincronização da campanha) reenviaria o formulário antigo e apagaria o que foi digitado depois.
    try {
      const actionPath = new URL(form.action).pathname;
      if (location.pathname === actionPath) history.replaceState(history.state, "", actionPath.replace(/\/$/, "") + (persisted ? "/edit" : "/new"));
    } catch (_) {}
    try { index = Math.min(steps.length - 1, Math.max(0, Number(sessionStorage.getItem(key)) || 0)); } catch (_) {}
    // Resumo na última etapa: confere os valores principais antes de concluir.
    const summary = form.querySelector("[data-creation-summary]");
    function refreshSummary() {
      if (!summary) return;
      const last = index === steps.length - 1;
      summary.hidden = !last;
      if (!last) return;
      const value = (selector) => form.querySelector(selector);
      const text = (el) => (el ? String(el.value ?? el.textContent).trim() : "");
      const set = (key, content) => { const node = summary.querySelector(`[data-summary="${key}"]`); if (node) node.textContent = content || "—"; };
      set("name", text(value("#character_sheet_name")));
      set("occupation", text(value("#character_sheet_occupation")));
      const generation = value("#character_sheet_generation");
      set("generation", generation?.selectedOptions?.[0]?.textContent.trim());
      const instincts = [...form.querySelectorAll("[data-instinct-value]:not([data-aptitude-value])")].reduce((sum, f) => sum + Number(f.value || 0), 0);
      set("instincts", `${instincts} de 9 pontos`);
      const aptitudes = [...form.querySelectorAll("[data-aptitude-value]")].reduce((sum, f) => sum + Number(f.value || 0), 0);
      set("aptitudes", `${aptitudes} de 7 pontos`);
      set("tug", `Determinação ${text(value("#character_sheet_determination_level")) || "?"} · Assimilação ${text(value("#character_sheet_assimilation_level")) || "?"}`);
      set("xp", text(form.querySelector("[data-investment-balance]")) ? `${text(form.querySelector("[data-investment-balance]"))} de 7 XP` : "");
      const packageSelect = value("#character_sheet_initial_equipment_package");
      set("package", packageSelect?.value ? packageSelect.selectedOptions[0].textContent.trim() : "Nenhum pacote escolhido");
    }
    form.addEventListener("input", refreshSummary);
    form.addEventListener("change", refreshSummary);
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
      refreshSummary();
      previous.hidden = index === 0;
      next.hidden = index === steps.length - 1;
      finish.hidden = index !== steps.length - 1;
      try { sessionStorage.setItem(key, index); } catch (_) {}
    }
    // Ao trocar de etapa a partir dos botões no fim da página, o título da nova etapa ficava acima da tela.
    function revealStep(reduced) {
      const top = steps[index].getBoundingClientRect().top;
      if (top >= 0) return;
      steps[index].scrollIntoView({ block: "start", behavior: reduced ? "auto" : "smooth" });
    }
    let changingStep = false;
    async function changeStep(target) {
      if (changingStep || target === index || target < 0 || target >= steps.length) return;
      if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
        index = target;
        display();
        revealStep(true);
        return;
      }
      changingStep = true;
      const outgoing = steps[index];
      const direction = target > index ? 1 : -1;
      const travel = 56 + Math.min(Math.abs(target - index), 4) * 18;
      const oldHeight = form.getBoundingClientRect().height;
      try {
        await outgoing.animate([
          { opacity: 1, transform: "translateX(0)" },
          { opacity: 0, transform: "translateX(" + (-direction * travel) + "px)" }
        ], { duration: 190, easing: "cubic-bezier(.4,0,1,1)", fill: "forwards" }).finished;
        outgoing.getAnimations().forEach((animation) => animation.cancel());
        index = target;
        display();
        const incoming = steps[index];
        incoming.classList.remove("step-enter");
        const newHeight = form.getBoundingClientRect().height;
        revealStep(false);
        const heightAnimation = form.animate([
          { height: oldHeight + "px" }, { height: newHeight + "px" }
        ], { duration: 400, easing: "cubic-bezier(.22,1,.36,1)" });
        const entryAnimation = incoming.animate([
          { opacity: 0, transform: "translateX(" + (direction * travel) + "px)" },
          { opacity: 1, transform: "translateX(0)" }
        ], { duration: 520, easing: "cubic-bezier(.16,1,.3,1)" });
        [...incoming.children].forEach((child, order) => child.animate([
          { opacity: 0, transform: "translateY(12px)" },
          { opacity: 1, transform: "translateY(0)" }
        ], { duration: 420, delay: Math.min(order, 6) * 50, easing: "cubic-bezier(.22,1,.36,1)", fill: "backwards" }));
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
    // Pendências da ficha: agrupadas por etapa, com navegação direta e destaque dos campos.
    const issuesPanel = form.querySelector("[data-creation-issues]");
    if (issuesPanel) {
      const stepIndex = new Map(steps.map((step, i) => [step.dataset.creationStep, i]));
      const stepFallbacks = { Instintos: ".instinct-points", Conhecimentos: ".instinct-points", "Práticas": ".instinct-points", Investimentos: ".investment-wallet", "Cabo de Guerra": ".tug-track", "Propósitos": ".purpose-composition", Equipamentos: ".equipment-grid" };
      const entries = [...issuesPanel.querySelectorAll("[data-issue-field]")].map((item) => {
        const stepName = item.closest("[data-issue-step]").dataset.issueStep;
        const step = steps[stepIndex.get(stepName)];
        const field = item.dataset.issueField;
        let targets = [];
        if (field === "purposes") targets = [...step.querySelectorAll(".purpose-writing textarea")];
        else if (field) {
          const control = form.elements["character_sheet[" + field + "]"];
          const element = control && (control.length && !control.tagName ? control[0] : control);
          if (element) targets = [element.type === "hidden" || element.hidden ? (element.closest(".instinct-card") || element) : element];
        } else {
          const fallback = step.querySelector(stepFallbacks[stepName] || "h2");
          if (fallback) targets = [fallback];
        }
        return { item, stepName, field, kind: item.dataset.issueKind, targets, notes: [], done: false };
      });
      const hasValue = (element) => !("value" in element) || String(element.value).trim() !== "";
      function mark(entry) {
        entry.targets.forEach((target) => {
          target.classList.add("has-issue");
          if (target.matches("input, textarea, select")) target.setAttribute("aria-invalid", "true");
          if ((!entry.field || target.matches("input, textarea, select")) && !(entry.field === "purposes" && hasValue(target))) {
            const note = document.createElement("p");
            note.className = "field-issue-msg";
            note.textContent = entry.item.dataset.issueText;
            target.after(note);
            entry.notes.push(note);
          }
        });
      }
      function unmark(entry) {
        entry.targets.forEach((target) => {
          if (!entries.some((other) => other !== entry && !other.done && other.targets.includes(target))) {
            target.classList.remove("has-issue");
            target.removeAttribute("aria-invalid");
          }
        });
        entry.notes.forEach((note) => note.remove());
        entry.notes = [];
      }
      function resolved(entry) {
        if (entry.field === "purposes") return entry.targets.every(hasValue);
        if (entry.field) {
          const target = entry.targets[0];
          if (!target || !target.matches("input, textarea, select")) return false;
          if (entry.kind === "blank" || entry.kind === "inclusion") return hasValue(target);
          if (["not_a_number", "greater_than_or_equal_to", "less_than_or_equal_to", "greater_than", "less_than"].includes(entry.kind)) {
            if (!hasValue(target)) return false;
            const number = Number(target.value);
            if (!Number.isFinite(number)) return false;
            if (target.min !== "" && number < Number(target.min)) return false;
            if (target.max !== "" && number > Number(target.max)) return false;
            return entry.field !== "age" || number >= 0;
          }
          return false;
        }
        const remaining = (selector) => form.querySelector(selector)?.textContent.trim();
        if (entry.stepName === "Propósitos") return [...form.querySelectorAll(".purpose-writing textarea")].filter(hasValue).length === 2;
        if (entry.stepName === "Cabo de Guerra") return Number(form.querySelector("#character_sheet_determination_level")?.value) + Number(form.querySelector("#character_sheet_assimilation_level")?.value) === 10;
        if (entry.stepName === "Instintos") return remaining("[data-instinct-remaining]") === "0";
        if (entry.stepName === "Conhecimentos" || entry.stepName === "Práticas") return remaining("[data-aptitude-remaining]") === "0";
        return false;
      }
      function refreshIssues() {
        entries.forEach((entry) => {
          if (entry.done || !resolved(entry)) return;
          entry.done = true;
          unmark(entry);
          const group = entry.item.closest("[data-issue-step]");
          entry.item.remove();
          if (!group.querySelector("[data-issue-field]")) group.remove();
          else group.querySelector("[data-issue-count]").textContent = group.querySelectorAll("[data-issue-field]").length;
        });
        const open = entries.filter((entry) => !entry.done);
        const pendingSteps = new Set(open.map((entry) => entry.stepName));
        [...navigation.children].forEach((button, i) => {
          const name = steps[i].dataset.creationStep;
          button.dataset.state = pendingSteps.has(name) ? "pending" : "done";
          button.setAttribute("aria-label", "Etapa " + (i + 1) + ": " + name + (pendingSteps.has(name) ? ", com pendências" : ", sem pendências"));
        });
        const summary = issuesPanel.querySelector("[data-issues-summary]");
        if (open.length) {
          summary.textContent = open.length === 1 ? "1 pendência" : open.length + " pendências";
        } else {
          issuesPanel.dataset.clear = "true";
          issuesPanel.querySelector(".creation-issues__text").textContent = "Tudo certo. Você já pode concluir a criação.";
          issuesPanel.querySelector("[data-issues-toggle]")?.remove();
          closePanel();
        }
      }
      const panel = issuesPanel.querySelector(".creation-issues__panel");
      const toggle = issuesPanel.querySelector("[data-issues-toggle]");
      function closePanel() {
        panel.hidden = true;
        toggle?.setAttribute("aria-expanded", "false");
      }
      function openPanel() {
        panel.hidden = false;
        toggle?.setAttribute("aria-expanded", "true");
        panel.querySelector("[data-issue-goto]")?.focus({ preventScroll: true });
      }
      entries.forEach(mark);
      refreshIssues();
      document.addEventListener("keydown", (event) => { if (event.key === "Escape" && !panel.hidden) { closePanel(); toggle?.focus(); } });
      document.addEventListener("click", (event) => { if (!panel.hidden && !issuesPanel.contains(event.target)) closePanel(); });
      issuesPanel.addEventListener("click", async (event) => {
        if (event.target.closest("[data-issues-toggle]")) { panel.hidden ? openPanel() : closePanel(); return; }
        if (event.target.closest("[data-issues-close]")) { closePanel(); toggle?.focus(); return; }
        const button = event.target.closest("[data-issue-goto]");
        if (!button) return;
        closePanel();
        await changeStep(stepIndex.get(button.dataset.issueGoto));
        const first = entries.find((entry) => !entry.done && entry.stepName === button.dataset.issueGoto)?.targets[0];
        if (!first) return;
        first.scrollIntoView({ block: "center", behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth" });
        if (first.matches("input:not([hidden]), textarea, select")) first.focus({ preventScroll: true });
      });
      ["input", "change", "click"].forEach((type) => form.addEventListener(type, () => setTimeout(refreshIssues, 0)));
    }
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
        // Reconcile IDs even after validation errors, using the submitted snapshot.
        const purposeFields = [...form.querySelectorAll('textarea[name*="[personal_purposes_attributes]"]')];
        const matches = matchDraftPurposes(purposeFields.map((field) => ({
          id: data.get(field.name.replace("[description]", "[id]")), description: data.get(field.name)
        })), result.purposes || []);
        purposeFields.forEach((field, index) => {
          const purpose = matches[index];
          if (!purpose?.id) return;
          const name = field.name.replace("[description]", "[id]");
          let input = [...form.querySelectorAll('input[type="hidden"]')].find((item) => item.name === name);
          if (!input) { input = document.createElement("input"); input.type = "hidden"; input.name = name; field.after(input); }
          input.value = purpose.id;
        });
        if (response.status !== 409 && result.revision) revision = result.revision;
        if (!response.ok) {
          conflict = response.status === 409;
          throw new Error((result.errors || ["Não foi possível salvar."]).join(" "));
        }
        persisted = true;
        const balance = form.querySelector("[data-xp-balance]");
        if (balance) balance.textContent = "Saldo salvo: " + result.balance + " XP.";
        status.textContent = dirty ? "Alterações pendentes…" : "Salvo.";
        if (!dirty) document.dispatchEvent(new CustomEvent("campaign:form-saved", { detail: { form } }));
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
        status.dataset.error = "true";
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
    form.addEventListener("click", (event) => {
      const stepper = event.target.closest("[data-investment-step]");
      if (!stepper) return;
      const input = stepper.closest(".investment-stepper").querySelector("[data-investment-upgrade]");
      const value = Number(input.value || 0) + Number(stepper.dataset.investmentStep);
      input.value = Math.min(Number(input.max), Math.max(Number(input.min), value));
      input.dispatchEvent(new Event("input", { bubbles: true }));
    });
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
      const unlocked = [], locked = [];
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
        const availability = card.querySelector("[data-trait-availability]");
        const state = !eligible ? "Requisitos não atendidos" : !affordable ? "XP insuficiente" : selected ? "Selecionada" : "Disponível";
        const usable = eligible && affordable;
        if (availability.dataset.usable !== undefined && availability.dataset.usable !== String(usable)) {
          (usable ? unlocked : locked).push(card.querySelector("h3")?.textContent.trim());
        }
        availability.dataset.usable = String(usable);
        availability.textContent = state;
      });
      // Anuncia só o que mudou, numa região única, para o leitor de tela não ler dezenas de cartões.
      const announcer = form.querySelector("[data-trait-announcer]");
      if (announcer && (unlocked.length || locked.length)) {
        announcer.textContent = traitAnnouncement(unlocked, locked);
      }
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


function animateSheetPanel(element, opening = true) {
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) return Promise.resolve();
  return element.animate(opening ? [{ opacity: 0, transform: "translateY(10px)" }, { opacity: 1, transform: "translateY(0)" }] : [{ opacity: 1, transform: "translateY(0)" }, { opacity: 0, transform: "translateY(-6px)" }], { duration: opening ? 300 : 180, easing: "cubic-bezier(.2,.7,.2,1)" }).finished.catch(() => {});
}
const returnToSheet = document.querySelector("[data-sheet-return]");
const historyDialog = document.querySelector("[data-sheet-history-dialog]");
if (historyDialog) {
  const content = historyDialog.querySelector("[data-sheet-history-content]");
  const opener = document.querySelector("[data-sheet-history-open]");
  let request;
  let closingHistory = false;
  async function closeHistory(backToSheet = false) {
    if (closingHistory || !historyDialog.open) return;
    closingHistory = true;
    await animateSheetPanel(historyDialog, false);
    historyDialog.close();
    closingHistory = false;
    if (backToSheet) returnToSheet?.click();
  }
  let lastHistoryUrl = null;
  async function loadHistory(url) {
    request?.abort();
    request = new AbortController();
    const mine = request;
    lastHistoryUrl = url;
    content.setAttribute("aria-busy", "true");
    content.innerHTML = historySkeletonHtml();
    try {
      const response = await fetch(url, { signal: request.signal, headers: { "Accept": "text/html" } });
      if (!response.ok || response.redirected) throw new Error("history");
      const page = new DOMParser().parseFromString(await response.text(), "text/html");
      page.querySelectorAll(".sheet-toasts, .ds-appbar").forEach((node) => node.remove()); // sem avisos nem cabeçalho do site no painel
      content.innerHTML = page.body.innerHTML;
      content.scrollTop = 0;
      historyDialog.dataset.syncUrl = url;
      animateSheetPanel(content);
    } catch (error) {
      if (error.name !== "AbortError") content.innerHTML = errorHtml("history");
    } finally { if (request === mine) content.removeAttribute("aria-busy"); }
  }
  content.addEventListener("click", (event) => {
    if (event.target.closest("[data-history-retry]")) loadHistory(lastHistoryUrl || opener.href);
  });
  opener.addEventListener("click", (event) => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    historyDialog.showModal();
    animateSheetPanel(historyDialog);
    loadHistory(opener.href);
  });
  content.addEventListener("click", (event) => {
    const link = event.target.closest("a");
    if (!link || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    const url = new URL(link.href);
    if (url.origin === location.origin && url.pathname === location.pathname) {
      event.preventDefault();
      closeHistory(true);
      return;
    }
    if (url.origin === location.origin && url.pathname.startsWith(new URL(opener.href).pathname)) {
      event.preventDefault();
      loadHistory(url.href);
    }
  });
  historyDialog.querySelector("[data-sheet-history-close]").addEventListener("click", () => closeHistory());
  historyDialog.querySelector("[data-history-return-sheet]").addEventListener("click", () => closeHistory(true));
  historyDialog.addEventListener("cancel", (event) => { event.preventDefault(); closeHistory(); });
  historyDialog.addEventListener("click", (event) => { if (event.target === historyDialog) { const rect = historyDialog.getBoundingClientRect(); if (event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom) closeHistory(); } });
  historyDialog.addEventListener("close", () => { request?.abort(); opener.focus(); });
}


// Delegation also supports aptitude names inside a historical version.
document.addEventListener("click", (event) => {
  const trigger = event.target.closest("[data-sheet-aptitude-reference]");
  if (!trigger) return;
  if (document.body.classList.contains("sheet-a")) return; // o painel novo (aptitude_panel.js) cuida da ficha atual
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


const campOpener = document.querySelector("[data-sheet-camp-open]");
if (campOpener) {
  const panel = document.querySelector("[data-sheet-camp-panel]");
  const content = panel.querySelector("[data-sheet-camp-content]");
  const sheet = document.querySelector("[data-sheet-main-content]");
  let busy = false;
  let switchingPanel = false;
  let sheetScroll = 0;
  let campScroll = 0;
  async function switchPanel(toCamp) {
    if (switchingPanel || panel.hidden === !toCamp) return;
    switchingPanel = true;
    if (toCamp) sheetScroll = window.scrollY;
    else campScroll = window.scrollY;
    const outgoing = toCamp ? sheet : panel;
    const incoming = toCamp ? panel : sheet;
    await animateSheetPanel(outgoing, false);
    outgoing.hidden = true;
    incoming.hidden = false;
    window.scrollTo({ top: toCamp ? campScroll : sheetScroll, behavior: "instant" });
    campOpener.toggleAttribute("aria-current", toCamp);
    if (toCamp) { campOpener.setAttribute("aria-current", "page"); returnToSheet.removeAttribute("aria-current"); }
    else { returnToSheet.setAttribute("aria-current", "page"); campOpener.removeAttribute("aria-current"); }
    await animateSheetPanel(incoming);
    switchingPanel = false;
  }
  function closeCamp() { switchPanel(false); }
  returnToSheet?.addEventListener("click", closeCamp);
  let campPrefetch = null;
  async function fetchCampHtml(url, options = {}) {
    const response = await fetch(url, { ...options, headers: { Accept: "text/html" } });
    if (!response.ok) throw new Error("camp");
    const page = new DOMParser().parseFromString(await response.text(), "text/html");
    if (new URL(response.url).pathname === "/session/new") throw new Error("session");
    page.querySelectorAll(".sheet-toasts").forEach((node) => node.remove()); // avisos pertencem à página atual
    page.querySelectorAll(".ds-appbar").forEach((node) => node.remove()); // o cabeçalho do site não entra no painel da ficha
    return page.body.innerHTML;
  }
  // Ao apontar/tocar no atalho, o HTML já começa a chegar: o clique costuma abrir sem espera.
  function prefetchCamp() {
    if (campPrefetch && Date.now() - campPrefetch.at < 8000) return;
    const promise = fetchCampHtml(campOpener.href);
    campPrefetch = { url: campOpener.href, at: Date.now(), promise };
    promise.catch(() => { if (campPrefetch?.promise === promise) campPrefetch = null; });
  }
  async function loadCamp(url, options = {}) {
    if (busy) return;
    busy = true; content.setAttribute("aria-busy", "true");
    const hadState = Boolean(content.querySelector(".camp-state:not(.camp-skeleton)"));
    try {
      let html;
      const prefetched = (options.method || "GET").toUpperCase() === "GET" && campPrefetch?.url === url && Date.now() - campPrefetch.at < 8000 ? campPrefetch : null;
      campPrefetch = null;
      if (prefetched) { try { html = await prefetched.promise; } catch (_) { html = await fetchCampHtml(url, options); } }
      else html = await fetchCampHtml(url, options);
      const before = readReserves(content);
      content.innerHTML = html;
      const state = content.querySelector(".camp-state:not(.camp-skeleton)");
      if (!hadState && state) state.dataset.enter = "";
      else flashReserves(content, diffReserves(before, readReserves(content)));
      document.dispatchEvent(new Event("campaign:camp-loaded"));
    } catch (_) {
      if (hadState) {
        const error = document.createElement("p"); error.setAttribute("role", "alert"); error.textContent = "Não foi possível carregar o acampamento. Reabra a aba para tentar novamente."; content.prepend(error);
      } else content.innerHTML = errorHtml("camp");
    } finally { busy = false; content.removeAttribute("aria-busy"); }
  }
  content.addEventListener("click", (event) => {
    if (!event.target.closest("[data-camp-retry]")) return;
    content.innerHTML = campSkeletonHtml();
    loadCamp(campOpener.href);
  });
  ["pointerenter", "focus", "touchstart"].forEach((type) => campOpener.addEventListener(type, prefetchCamp, { passive: true }));
  campOpener.addEventListener("click", (event) => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault(); campSaveBlocked = false;
    if (!content.children.length) content.innerHTML = campSkeletonHtml();
    switchPanel(true); loadCamp(campOpener.href);
  });
  panel.querySelector("[data-sheet-camp-close]").addEventListener("click", closeCamp);
  content.addEventListener("submit", (event) => {
    event.preventDefault();
    const form = event.target;
    if (form.dataset.campSubmitting === "true") return;
    form.dataset.campSubmitting = "true";
    const data = new FormData(form);
    if (event.submitter?.name) data.append(event.submitter.name, event.submitter.value);
    const controls = [...form.querySelectorAll('button[type="submit"], input[type="submit"]')].map((button) => [button, button.disabled]);
    controls.forEach(([button]) => { button.disabled = true; });
    form.setAttribute("aria-busy", "true");
    loadCamp(form.action, { method: form.method.toUpperCase(), body: data }).finally(() => {
      delete form.dataset.campSubmitting;
      controls.forEach(([button, disabled]) => { button.disabled = disabled; });
      form.removeAttribute("aria-busy");
      document.dispatchEvent(new CustomEvent("campaign:write-finished", { detail: { form } }));
    });
  });
  content.addEventListener("click", (event) => {
    const link = event.target.closest("a");
    if (!link || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    const url = new URL(link.href);
    if (url.origin !== location.origin) return;
    event.preventDefault();
    if (url.pathname === new URL(campOpener.href).pathname.replace(/\/camp$/, "")) closeCamp();
    else loadCamp(url.href);
  });
}

let sheetActionBusy = false;
document.addEventListener("submit", async (event) => {
  const form = event.target.closest("form[data-sheet-action]");
  if (!form) return;
  event.preventDefault();
  if (sheetActionBusy) return;
  sheetActionBusy = true;
  const feedback = document.querySelector("[data-sheet-action-status]");
  const controls = [...document.querySelectorAll('form[data-sheet-action] button, form[data-sheet-action] input[type="submit"], [data-resource-position]')];
  const previouslyDisabled = controls.map((button) => button.disabled);
  const data = new FormData(form);
  if (event.submitter?.name) data.append(event.submitter.name, event.submitter.value);
  controls.forEach((button) => { button.disabled = true; });
  feedback.textContent = "Salvando…";
  feedback.classList.remove("sheet-action-error");
  const dialogFeedback = form.closest("dialog")?.querySelector("[data-resource-dialog-feedback], [data-inventory-dialog-feedback], [data-aptitude-feedback]");
  if (dialogFeedback) dialogFeedback.textContent = "Salvando…";
  let saved = false;
  try {
    const response = await fetch(form.action, { method: form.method.toUpperCase(), body: data, headers: { Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content } });
    if (!response.headers.get("content-type")?.includes("application/json")) throw new Error("Sua sessão pode ter expirado. Atualize a ficha antes de tentar novamente.");
    const result = await response.json();
    if (!response.ok) throw new Error(result.message || "Não foi possível salvar a alteração.");
    saved = true;
    const pageResponse = await fetch(location.href, { headers: { Accept: "text/html" }, cache: "no-store" });
    if (!pageResponse.ok) throw new Error("Alteração salva. Atualize a ficha para conferir os valores.");
    const page = new DOMParser().parseFromString(await pageResponse.text(), "text/html");
    const dashboard = page.querySelector(".character-dashboard");
    if (!dashboard) throw new Error("Alteração salva. Atualize a ficha para conferir os valores.");
    const openItems = [...document.querySelectorAll(".character-dashboard details[open]")].map((element) => element.closest("[data-inventory-item]")?.dataset.inventoryItem).filter(Boolean);
    if (form.dataset.resourceAdjustment) {
      form.dispatchEvent(new CustomEvent("resource:saved"));
      if (!(window.matchMedia("(prefers-reduced-motion: reduce)").matches && document.documentElement.dataset.motion !== "full")) await new Promise((resolve) => setTimeout(resolve, 340));
    }
    form.closest("dialog")?.close();
    document.querySelector(".character-dashboard").innerHTML = dashboard.innerHTML;
    document.querySelectorAll("[data-inventory-item]").forEach((item) => { if (openItems.includes(item.dataset.inventoryItem)) item.querySelector("details")?.setAttribute("open", ""); });
    const atmosphere = page.querySelector(".sheet-injury-atmosphere");
    if (atmosphere) document.querySelector(".sheet-injury-atmosphere").setAttribute("style", atmosphere.getAttribute("style"));
    document.dispatchEvent(new CustomEvent("sheet:state-updated", { detail: { page } }));
    if (form.dataset.aptitudeAdjustment) {
      const shop = document.querySelector("#experience-shop");
      const updatedShop = page.querySelector("#experience-shop");
      if (shop && updatedShop) { updatedShop.open = shop.open; shop.replaceWith(updatedShop); }
      document.dispatchEvent(new CustomEvent("campaign:page-refreshed", { detail: { version: page.querySelector('meta[name="campaign-sync-version"]')?.content } }));
    }
    feedback.textContent = result.message;
  } catch (error) {
    const message = error instanceof TypeError ? (saved ? "A alteração foi salva, mas a ficha não atualizou. Recarregue antes de fazer outro ajuste." : "Sem conexão com o servidor. A alteração não foi confirmada; confira a ficha antes de tentar novamente.") : error.message;
    feedback.textContent = message;
    if (dialogFeedback) dialogFeedback.textContent = message;
    feedback.classList.add("sheet-action-error");
  } finally {
    controls.forEach((button, index) => { button.disabled = previouslyDisabled[index]; });
    sheetActionBusy = false;
    document.dispatchEvent(new CustomEvent("campaign:write-finished", { detail: { form } }));
  }
});


document.addEventListener("click", (event) => {
  const tugPicker = event.target.closest("[data-tug-max-picker]");
  if (tugPicker) {
    const dialog = document.querySelector("[data-tug-dialog]");
    if (!dialog) return;
    dialog.querySelector('[name="character_sheet[resource]"]').value = tugPicker.dataset.tugMaxPicker;
    dialog.querySelector('[name="character_sheet[expected_current]"]').value = tugPicker.dataset.tugMaxCurrent;
    dialog.querySelector("[data-tug-dialog-title]").textContent = `Limite de ${tugPicker.dataset.tugMaxLabel}`;
    const input = dialog.querySelector("[data-tug-dialog-value]");
    input.value = tugPicker.dataset.tugMaxCurrent;
    dialog.querySelector("[data-resource-dialog-feedback]").textContent = "";
    dialog.showModal();
    input.dispatchEvent(new Event("input", { bubbles: true }));
    input.focus();
    input.select();
    return;
  }
  if (event.target.closest("[data-tug-dialog-close]")) event.target.closest("dialog").close();
  if (event.target.closest("[data-resource-dialog-close]")) event.target.closest("dialog").close();
  if (event.target.matches("[data-resource-dialog]")) {
    const rect = event.target.getBoundingClientRect();
    if (event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom) event.target.close();
  }
});
document.addEventListener("input", (event) => {
  if (!event.target.matches("[data-tug-dialog-value]")) return;
  const field = event.target.form.querySelector('[name="character_sheet[resource]"]').value;
  const counterpart = field === "determination_level" ? "Assimilação" : "Determinação";
  const value = Number(event.target.value);
  event.target.form.querySelector("[data-tug-counterpart]").textContent = event.target.value === "" || !Number.isInteger(value) || value < 0 || value > 10 ? "Escolha um valor entre 0 e 10." : `${counterpart} ficará com limite ${10 - value}.`;
});


document.addEventListener("click", (event) => {
  const symbol = event.target.closest("[data-resource-position]");
  if (!symbol || symbol.disabled || sheetActionBusy) return;
  const form = document.querySelector("[data-resource-dialog] form[data-sheet-action]");
  const current = Number(symbol.dataset.resourceCurrent);
  const target = Number(symbol.dataset.resourceTarget);
  const delta = target - current;
  if (!delta) return;
  form.querySelector('[name="character_sheet[resource]"]').value = symbol.dataset.resourcePosition;
  form.querySelector('[name="character_sheet[expected_current]"]').value = current;
  form.querySelector('[name="amount"]').value = Math.abs(delta);
  const submitter = form.querySelector('[name="direction"]');
  submitter.value = delta > 0 ? "1" : "-1";
  submitter.disabled = false;
  form.requestSubmit(submitter);
});

// Última leitura das Reservas confirmadas pelo servidor: serve só para destacar o que realmente mudou.
let campReserveSnapshot = null;
document.addEventListener("campaign:camp-loaded", () => { const area = document.querySelector("[data-sheet-camp-content], .camp-workspace"); if (area) campReserveSnapshot = readReserves(area); });
let campSaveQueue = Promise.resolve();
let campSaveBlocked = false;
let campNotesTimer;
function queueCampSave(form) {
  const workspace = form.closest(".camp-workspace");
  const feedback = workspace.querySelector("[data-camp-autosave-status]");
  campSaveQueue = campSaveQueue.then(async () => {
    if (!form.isConnected || campSaveBlocked) return;
    if (!form.reportValidity()) return;
    feedback.textContent = "Registrando alterações…";
    try {
      const sentData = new FormData(form);
      const response = await fetch(form.action, { method: "POST", body: sentData, headers: { Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content } });
      if (!response.headers.get("content-type")?.includes("application/json")) throw new Error("Atualize o acampamento antes de continuar.");
      const result = await response.json();
      if (!response.ok) throw new Error(result.message);
      workspace.querySelectorAll('input[name="revision"]').forEach((field) => { field.value = result.revision; });
      workspace.querySelector(".camp-total strong").textContent = result.total;
      { const now = readReserves(workspace); if (campReserveSnapshot) flashReserves(workspace, diffReserves(campReserveSnapshot, now)); campReserveSnapshot = now; }
      workspace.querySelectorAll("[data-camp-resource]").forEach((tile) => { tile.classList.toggle("camp-reserve-empty", Number(tile.querySelector("input").value) === 0); });
      feedback.textContent = "Alterações registradas.";
      feedback.classList.remove("camp-save-error");
      document.dispatchEvent(new CustomEvent("campaign:form-saved", { detail: { form, data: sentData } }));
    } catch (error) {
      campSaveBlocked = true;
      feedback.textContent = error instanceof TypeError ? "Sem conexão. Confira os valores e reabra o acampamento antes de continuar." : error.message;
      feedback.classList.add("camp-save-error");
    }
  });
}
document.addEventListener("change", (event) => {
  const form = event.target.form;
  if (!form?.matches("[data-camp-autosave]")) return;
  clearTimeout(campNotesTimer);
  queueCampSave(form);
});
document.addEventListener("input", (event) => {
  const form = event.target.form;
  if (!form?.matches("[data-camp-autosave]") || event.target.tagName !== "TEXTAREA") return;
  clearTimeout(campNotesTimer);
  campNotesTimer = setTimeout(() => queueCampSave(form), 900);
});


document.addEventListener("click", (event) => {
  if (event.target.closest("[data-inventory-add-open]")) document.querySelector("[data-inventory-add-dialog]").showModal();
  if (event.target.closest("[data-inventory-add-close]")) event.target.closest("dialog").close();
});
function filterInventoryCatalog(dialog) {
  const normalize = (text) => text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
  const query = normalize(dialog.querySelector("[data-inventory-catalog-search]").value);
  const kind = dialog.querySelector("[data-inventory-catalog-kind]").value;
  let visible = 0;
  dialog.querySelectorAll("[data-catalog-name]").forEach((option) => {
    option.hidden = !normalize(option.dataset.catalogName).includes(query) || (kind && option.dataset.catalogKind !== kind);
    if (!option.hidden) visible++;
    const radio = option.querySelector("input");
    if (option.hidden && radio.checked) radio.checked = false;
  });
  dialog.querySelector("[data-inventory-catalog-empty]").hidden = visible > 0;
  dialog.querySelector('input[type="submit"]').disabled = !dialog.querySelector('input[name="inventory[catalog_key]"]:checked');
}
document.addEventListener("input", (event) => { if (event.target.matches("[data-inventory-catalog-search]")) filterInventoryCatalog(event.target.closest("dialog")); });
document.addEventListener("change", (event) => { if (event.target.matches("[data-inventory-catalog-kind]")) filterInventoryCatalog(event.target.closest("dialog")); });

document.addEventListener("change", (event) => {
  if (event.target.matches('[data-inventory-add-dialog] input[type="radio"]')) {
    event.target.closest("dialog").querySelector('input[type="submit"]').disabled = false;
  }
});

document.addEventListener("click", (event) => {
  const button = event.target.closest("[data-assimilation-count]");
  if (!button) return;
  const input = button.closest(".assimilation-symbol-counter").querySelector('input[type="number"]');
  const current = Number.parseInt(input.value, 10) || 0;
  input.value = Math.max(0, current + Number(button.dataset.assimilationCount));
  input.dispatchEvent(new Event("input", { bubbles: true }));
  input.animate([{ opacity: .4, transform: "translateY(3px)" }, { opacity: 1, transform: "translateY(0)" }], { duration: matchMedia("(prefers-reduced-motion: reduce)").matches ? 0 : 180 });
});

document.addEventListener("click", (event) => {
  const slot = event.target.closest("[data-card-slot]");
  if (!slot) return;
  const group = slot.closest("[data-card-selection]");
  const dialog = document.createElement("dialog");
  dialog.className = "assimilation-rank-dialog";
  dialog.dataset.cardCategory = group.closest("[data-card-category]").dataset.cardCategory;
  dialog.style.setProperty("--draw-color", getComputedStyle(group.closest("[data-card-category]")).getPropertyValue("--draw-color"));
  const title = document.createElement("h2");
  title.textContent = "Qual carta você sorteou?";
  const hint = document.createElement("p");
  hint.textContent = "Escolha o valor da carta física.";
  const grid = document.createElement("div");
  grid.className = "assimilation-rank-grid";
  group.dataset.allowedRanks.split(",").filter(Boolean).forEach((rank) => {
    const choice = document.createElement("button");
    choice.type = "button";
    const value = document.createElement("strong");
    value.textContent = rank;
    const suit = document.createElement("span");
    suit.textContent = group.dataset.suit;
    suit.setAttribute("aria-hidden", "true");
    choice.append(value, suit);
    choice.setAttribute("aria-label", `Carta ${rank}`);
    choice.setAttribute("aria-pressed", String(slot.dataset.rank === rank));
    choice.addEventListener("click", () => {
      slot.dataset.rank = rank;
      slot.querySelector("strong").textContent = rank;
      slot.querySelector("span").textContent = group.dataset.suit;
      slot.setAttribute("aria-label", `Carta ${rank}; clique para trocar`);
      const input = group.parentElement.querySelector("[data-card-selection-value]");
      input.value = [...group.querySelectorAll("[data-card-slot]")].map((item) => item.dataset.rank).filter(Boolean).join(", ");
      input.dispatchEvent(new Event("change", { bubbles: true }));
      dialog.close();
    });
    grid.append(choice);
  });
  const close = document.createElement("button");
  close.type = "button";
  close.className = "assimilation-rank-close";
  close.textContent = "Voltar";
  close.addEventListener("click", () => dialog.close());
  dialog.append(title, hint, grid, close);
  dialog.addEventListener("close", () => { dialog.remove(); slot.focus(); });
  dialog.addEventListener("click", (click) => {
    if (click.target !== dialog) return;
    const rect = dialog.getBoundingClientRect();
    if (click.clientX < rect.left || click.clientX > rect.right || click.clientY < rect.top || click.clientY > rect.bottom) dialog.close();
  });
  document.body.append(dialog);
  dialog.showModal();
});

document.addEventListener("click", (event) => {
  const button = event.target.closest("[data-preview-mutation-buy]");
  if (!button || button.disabled) return;
  const balances = Object.fromEntries([...document.querySelectorAll("[data-assimilation-balance]")].map((node) => [node.dataset.assimilationBalance, node]));
  const cost = JSON.parse(button.dataset.cost);
  if (Object.entries(cost).some(([key, amount]) => Number(balances[key].textContent) < amount)) return;
  Object.entries(cost).forEach(([key, amount]) => { balances[key].textContent = Number(balances[key].textContent) - amount; });
  button.dataset.purchased = "true";
  button.textContent = "✓ Adquirida na demonstração";
  document.querySelectorAll("[data-preview-mutation-buy]").forEach((option) => {
    const price = JSON.parse(option.dataset.cost);
    option.disabled = option.dataset.purchased === "true" || Number(option.dataset.level) > Number(option.dataset.eventLevel) || Object.entries(price).some(([key, amount]) => Number(balances[key].textContent) < amount);
    const card = option.closest(".assimilation-mutation-option");
    if (card) card.hidden = option.dataset.purchased !== "true" && option.disabled; // só ficam as opções possíveis
  });
  const note = document.querySelector(".assimilation-shop-preview-note");
  note.textContent = Object.values(balances).every((node) => Number(node.textContent) === 0) ? "Todos os símbolos foram gastos na demonstração. Sua ficha real permanece intacta." : "Mutação adquirida na demonstração. O saldo acima já foi atualizado; sua ficha real permanece intacta.";
  note.setAttribute("role", "status");
});

document.addEventListener("click", async (event) => {
  const button = event.target.closest("[data-copy-invitation]");
  if (!button) return;
  const container = button.closest(".master-invitation-ready");
  const input = container.querySelector("[data-invitation-url]");
  const status = container.querySelector("[data-copy-invitation-status]");
  try {
    await navigator.clipboard.writeText(input.value);
    status.textContent = "Link copiado. Agora é só enviar ao jogador.";
  } catch {
    input.focus();
    input.select();
    status.textContent = "Selecionei o link. Use Ctrl+C ou a opção Copiar do seu dispositivo.";
  }
});

function filterMasterRules(screen) {
  const normalize = (value) => value.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  const words = normalize(screen.querySelector("[data-master-rule-search]").value.trim()).split(/\s+/).filter(Boolean);
  let visible = 0;
  screen.querySelectorAll("[data-master-rule]").forEach((section) => {
    const text = normalize(section.textContent);
    const matches = words.every((word) => text.includes(word));
    section.hidden = !matches;
    if (matches) visible += 1;
  });
  screen.querySelector("[data-master-rule-search-status]").textContent = words.length ? (visible ? `${visible} tópico(s) encontrado(s).` : "Nenhuma regra encontrada. Tente outro termo, como Saúde, dados ou repouso.") : "";
}
document.addEventListener("input", (event) => {
  if (event.target.matches("[data-master-rule-search]")) filterMasterRules(event.target.closest("[data-master-screen]"));
});
document.addEventListener("click", (event) => {
  const link = event.target.closest('[data-master-screen] nav a[href^="#"]');
  if (!link) return;
  const screen = link.closest("[data-master-screen]");
  screen.querySelector("[data-master-rule-search]").value = "";
  filterMasterRules(screen);
});

function updateXpDistribution(form) {
  const amount = Number(form.querySelector("[data-xp-amount]").value);
  const direction = form.querySelector("[data-xp-direction]:checked")?.value || "grant";
  const validAmount = Number.isInteger(amount) && amount >= 1 && amount <= 2147483647;
  let selected = 0;
  let invalidBalance = false;
  form.querySelectorAll("[data-xp-player]").forEach((row) => {
    const checked = row.querySelector("[data-xp-target]").checked;
    const balance = Number(row.dataset.xpBalance);
    const after = balance + (direction === "grant" ? amount : -amount);
    const output = row.querySelector("[data-xp-after]");
    output.textContent = checked && validAmount ? `→ ${after} XP` : "";
    output.dataset.insufficient = String(checked && validAmount && (after < 0 || after > 2147483647));
    if (checked) { selected += 1; invalidBalance ||= validAmount && (after < 0 || after > 2147483647); }
  });
  form.querySelector("[data-xp-summary]").textContent = !selected ? "Selecione os jogadores para conferir a distribuição." : !validAmount ? "Informe uma quantidade inteira de XP maior que zero." : invalidBalance ? "Um dos saldos não permite essa alteração. Ajuste o valor ou os jogadores selecionados." : `${direction === "grant" ? "Conceder" : "Retirar"} ${amount} XP ${direction === "grant" ? "para" : "de"} cada um dos ${selected} personagem(ns) selecionado(s). Total: ${amount * selected} XP.`;
  form.querySelector("[data-xp-submit-label]").textContent = direction === "grant" ? "Conceder XP" : "Confirmar retirada";
  form.querySelector("[data-xp-submit]").disabled = !selected || !validAmount || invalidBalance;
}
document.addEventListener("input", (event) => { const form = event.target.closest("[data-xp-distribution]"); if (form) updateXpDistribution(form); });
document.addEventListener("change", (event) => { const form = event.target.closest("[data-xp-distribution]"); if (form) updateXpDistribution(form); });
document.addEventListener("click", (event) => {
  const button = event.target.closest("[data-xp-select], [data-xp-step]");
  if (!button) return;
  const form = button.closest("[data-xp-distribution]");
  if (button.dataset.xpSelect) form.querySelectorAll("[data-xp-target]").forEach((input) => { input.checked = button.dataset.xpSelect === "all"; });
  else {
    const input = form.querySelector("[data-xp-amount]");
    input.value = Math.max(1, Math.min(2147483647, (Number(input.value) || 1) + Number(button.dataset.xpStep)));
  }
  updateXpDistribution(form);
});
function initializeXpDistribution() { document.querySelectorAll("[data-xp-distribution]").forEach(updateXpDistribution); }
document.addEventListener("turbo:load", initializeXpDistribution);
initializeXpDistribution();

document.addEventListener("click", (event) => {
  const trigger = event.target.closest("[data-master-resource]");
  const dialog = document.querySelector("[data-master-resource-dialog]");
  if (trigger && dialog) {
    dialog.dataset.memberId = trigger.dataset.memberId;
    dialog.dataset.resource = trigger.dataset.masterResource;
    dialog.dataset.expectedCurrent = trigger.dataset.current || "unknown";
    dialog.querySelector("[data-master-resource-form]").action = trigger.dataset.updateUrl;
    dialog.querySelector("[data-master-resource-player]").textContent = trigger.dataset.playerName;
    dialog.querySelector("[data-master-resource-title]").textContent = trigger.dataset.resourceLabel;
    const isLimit = trigger.dataset.masterResource.endsWith("_level");
    dialog.querySelector("[data-master-resource-current]").textContent = isLimit ? "Os dois limites somam 10. Os pontos atuais acompanham a mudança." : `Atual: ${trigger.dataset.current || "Não informado"} · Máximo: ${trigger.dataset.maximum}`;
    const formLabel = dialog.querySelector('[for="master-resource-value"]');
    formLabel.textContent = isLimit ? "Novo limite máximo" : "Novo valor atual";
    const input = dialog.querySelector('[name="value"]');
    input.value = trigger.dataset.current;
    input.max = trigger.dataset.maximum;
    dialog.querySelector("[data-master-resource-feedback]").textContent = "";
    dialog.showModal();
    input.focus();
    input.select();
    return;
  }
  if (event.target.closest("[data-master-resource-close]")) dialog?.close();
  if (event.target === dialog) {
    const rect = dialog.getBoundingClientRect();
    if (event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom) dialog.close();
  }
});
document.addEventListener("submit", async (event) => {
  const form = event.target.closest("[data-master-resource-form]");
  if (!form) return;
  event.preventDefault();
  if (form.dataset.saving === "true") return;
  const dialog = form.closest("dialog");
  const feedback = dialog.querySelector("[data-master-resource-feedback]");
  form.dataset.saving = "true";
  const button = form.querySelector('[type="submit"]');
  button.disabled = true;
  feedback.textContent = "Salvando…";
  const resource = dialog.dataset.resource;
  const memberId = dialog.dataset.memberId;
  try {
    const response = await fetch(form.action, { method: "PATCH", headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content }, body: JSON.stringify({ character_sheet: { resource, value: form.querySelector('[name="value"]').value, expected_current: dialog.dataset.expectedCurrent } }) });
    const result = await response.json();
    if (!response.ok) throw new Error(result.message || "Não foi possível salvar o recurso.");
    const card = [...document.querySelectorAll("[data-master-player]")].find((item) => item.dataset.masterPlayer === memberId);
    const limits = { health_points: "maximum_health", determination_points: "determination_level", assimilation_points: "assimilation_level" };
    card.querySelectorAll("[data-master-resource]").forEach((control) => {
      const field = control.dataset.masterResource;
      control.dataset.current = result.resources[field] ?? "";
      control.dataset.maximum = limits[field] ? result.resources[limits[field]] : 10;
      control.querySelector("[data-master-resource-value]").textContent = limits[field] ? `${result.resources[field] ?? "—"}/${result.resources[limits[field]]}` : result.resources[field];
    });
    card.querySelector("[data-master-player-condition]").textContent = result.resources.health_status;
    document.dispatchEvent(new CustomEvent("campaign:form-saved", { detail: { form } }));
    dialog.close();
  } catch (error) { feedback.textContent = error instanceof TypeError ? "Falha na conexão. Atualize a mesa para conferir o valor antes de tentar novamente." : error.message; }
  finally { button.disabled = false; form.dataset.saving = "false"; document.dispatchEvent(new CustomEvent("campaign:write-finished", { detail: { form } })); }
});

function updateAssimilationStart(form) {
  const player = form.querySelector("[data-assimilation-player]:checked");
  const kind = form.querySelector("[data-assimilation-kind]:checked")?.value;
  const ready = player && (kind === "advancement" ? player.dataset.advancementReady === "true" : player.dataset.initialReady === "true");
  form.querySelector("[data-assimilation-start-submit]").disabled = !ready;
  form.querySelector("[data-assimilation-start-message]").textContent = !player ? "Selecione um personagem para continuar." : ready ? `O evento será iniciado para ${player.dataset.playerName}.` : kind === "advancement" ? "O avanço exige Determinação atual zerada e pelo menos um nível de Determinação disponível." : "As Assimilações iniciais deste personagem já foram registradas.";
}
document.addEventListener("change", (event) => { const form = event.target.closest("[data-assimilation-start]"); if (form) updateAssimilationStart(form); });
function initializeAssimilationStart() { document.querySelectorAll("[data-assimilation-start]").forEach(updateAssimilationStart); }
document.addEventListener("turbo:load", initializeAssimilationStart);
initializeAssimilationStart();

document.addEventListener("campaign:panel-refreshed", (event) => {
  if (event.detail.kind === "camp") campSaveBlocked = false;
});

function updateInitialEquipmentSettings(form) {
  const allowed = form.querySelector("[data-initial-extras-allowed]").checked;
  const settings = form.querySelector("[data-initial-extras-settings]");
  settings.disabled = !allowed;
  const selected = form.querySelector("[data-initial-scarcity]:checked");
  form.querySelectorAll("[data-initial-scarcity]").forEach((input) => { input.required = allowed; });
  form.querySelector("[data-initial-equipment-summary]").textContent = !allowed ? "Os jogadores não poderão escolher equipamentos extras." : selected ? `Extras autorizados: até 3 equipamentos comuns ou 1 artefato, com Escassez até ${selected.value} — ${selected.dataset.scarcityLabel}.` : "Escolha o limite de Escassez para autorizar os equipamentos extras.";
  form.querySelector('[type="submit"]').disabled = allowed && !selected;
}
document.addEventListener("change", (event) => { const form = event.target.closest("[data-initial-equipment-settings]"); if (form) updateInitialEquipmentSettings(form); });
function initializeInitialEquipmentSettings() { document.querySelectorAll("[data-initial-equipment-settings]").forEach(updateInitialEquipmentSettings); }
document.addEventListener("turbo:load", initializeInitialEquipmentSettings);
initializeInitialEquipmentSettings();

// Attribute effects use the same authorized, conflict-checked write flow as sheet resources.
document.addEventListener("click", (event) => {
  const trigger = event.target.closest("[data-aptitude-picker]");
  if (trigger) {
    const dialog = document.querySelector("[data-aptitude-dialog]");
    dialog.querySelector("[data-aptitude-title]").textContent = trigger.dataset.aptitudeLabel;
    dialog.querySelector('[name="aptitude[attribute]"]').value = trigger.dataset.aptitudePicker;
    dialog.querySelector('[name="aptitude[expected_current]"]').value = trigger.dataset.aptitudeCurrent;
    const value = dialog.querySelector('[name="aptitude[value]"]');
    value.value = trigger.dataset.aptitudeCurrent;
    value.min = trigger.dataset.aptitudeMin;
    value.max = trigger.dataset.aptitudeMax;
    dialog.querySelector('[name="aptitude[reason]"]').value = "";
    dialog.querySelector("[data-aptitude-feedback]").textContent = "";
    dialog.showModal();
    value.focus();
    value.select();
  }
  if (event.target.closest("[data-aptitude-close]")) event.target.closest("dialog").close();
});
