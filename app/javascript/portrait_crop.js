const WIDTH = 840;
const HEIGHT = 1080;
const MAX_UPLOAD = 5 * 1024 * 1024;
const ACCEPTED = new Set(["image/jpeg", "image/png", "image/webp"]);

export function portraitPlacement(width, height, zoom = 1, offsetX = 0, offsetY = 0) {
  const scale = Math.max(WIDTH / width, HEIGHT / height) * zoom;
  const drawWidth = width * scale;
  const drawHeight = height * scale;
  const x = Math.max((WIDTH - drawWidth) / 2, Math.min((drawWidth - WIDTH) / 2, offsetX));
  const y = Math.max((HEIGHT - drawHeight) / 2, Math.min((drawHeight - HEIGHT) / 2, offsetY));
  return { left: (WIDTH - drawWidth) / 2 + x, top: (HEIGHT - drawHeight) / 2 + y, drawWidth, drawHeight, offsetX: x, offsetY: y };
}

if (typeof document !== "undefined") {
  const states = new WeakMap();

  function draw(form) {
    const state = states.get(form);
    if (!state?.image) return;
    const canvas = form.querySelector("[data-portrait-canvas]");
    const placement = portraitPlacement(state.image.naturalWidth, state.image.naturalHeight, state.zoom, state.x, state.y);
    state.x = placement.offsetX;
    state.y = placement.offsetY;
    const context = canvas.getContext("2d");
    context.clearRect(0, 0, WIDTH, HEIGHT);
    context.drawImage(state.image, placement.left, placement.top, placement.drawWidth, placement.drawHeight);
  }

  function status(form, message) {
    form.querySelector("[data-portrait-status]").textContent = message;
  }

  function initializeExistingPortrait(form) {
    if (states.has(form)) return;
    const existing = form.closest(".character-portrait")?.querySelector(":scope > img");
    if (!existing) return;
    const image = new Image();
    image.onload = () => {
      if (states.has(form)) return;
      states.set(form, { image, zoom: 1, x: 0, y: 0 });
      form.querySelector("[data-portrait-crop]").hidden = false;
      form.querySelector("[data-portrait-file]").required = false;
      form.querySelector("[data-portrait-file-name]").textContent = "Retrato atual · ajuste o recorte ou escolha outra imagem";
      draw(form);
    };
    image.src = existing.src;
  }

  // Editor de retrato como painel modal (ficha "Arquivo Biológico"): fecha por ×, Esc ou clique fora.
  document.addEventListener("click", (event) => {
    if (event.target.matches?.("[data-portrait-close]")) event.target.closest("details").open = false;
    else if (event.target.matches?.("details.portrait-editor[open]") && document.body.classList.contains("sheet-a")) event.target.open = false;
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") document.querySelectorAll("details.portrait-editor[open]").forEach((d) => { d.open = false; });
  });

  document.addEventListener("toggle", (event) => {
    if (event.target.matches?.("details.portrait-editor[open]")) initializeExistingPortrait(event.target.querySelector("[data-portrait-form]"));
  }, true);

  document.addEventListener("change", (event) => {
    if (!event.target.matches("[data-portrait-file]")) return;
    const input = event.target;
    const form = input.form;
    const file = input.files[0];
    const preview = form.querySelector("[data-portrait-crop]");
    const submit = form.querySelector('[type="submit"]');
    form.querySelector("[data-portrait-file-name]").textContent = file?.name || "Nenhuma imagem selecionada";
    preview.hidden = true;
    submit.disabled = true;
    states.delete(form);
    status(form, "");
    if (!file) { initializeExistingPortrait(form); return; }
    if (!ACCEPTED.has(file.type) || file.size < 1 || file.size > MAX_UPLOAD) {
      status(form, "Escolha uma imagem JPG, PNG ou WebP de até 5 MB.");
      return;
    }

    const url = URL.createObjectURL(file);
    const image = new Image();
    const state = { image: null, zoom: 1, x: 0, y: 0, file };
    states.set(form, state);
    image.onload = () => {
      URL.revokeObjectURL(url);
      if (states.get(form) !== state) return;
      if (image.naturalWidth * image.naturalHeight > 24_000_000) {
        status(form, "A imagem é grande demais. Use até 24 megapixels.");
        return;
      }
      state.image = image;
      form.querySelector("[data-portrait-zoom]").value = "1";
      preview.hidden = false;
      submit.disabled = false;
      draw(form);
    };
    image.onerror = () => {
      URL.revokeObjectURL(url);
      if (states.get(form) === state) status(form, "Não foi possível abrir esta imagem.");
    };
    image.src = url;
  });

  document.addEventListener("input", (event) => {
    if (!event.target.matches("[data-portrait-zoom]")) return;
    const form = event.target.closest("[data-portrait-form]");
    const state = states.get(form);
    if (!state?.image) return;
    state.zoom = Number(event.target.value);
    draw(form);
  });

  document.addEventListener("click", (event) => {
    if (!event.target.matches("[data-portrait-reset]")) return;
    const form = event.target.closest("[data-portrait-form]");
    const state = states.get(form);
    if (!state?.image) return;
    Object.assign(state, { zoom: 1, x: 0, y: 0 });
    form.querySelector("[data-portrait-zoom]").value = "1";
    draw(form);
  });

  let dragging;
  document.addEventListener("pointerdown", (event) => {
    if (!event.target.matches("[data-portrait-canvas]")) return;
    const form = event.target.closest("[data-portrait-form]");
    if (!states.get(form)?.image) return;
    dragging = { canvas: event.target, form, x: event.clientX, y: event.clientY };
    event.target.setPointerCapture(event.pointerId);
  });
  document.addEventListener("pointermove", (event) => {
    if (!dragging || dragging.canvas !== event.target) return;
    const state = states.get(dragging.form);
    if (!state?.image) return;
    state.x += (event.clientX - dragging.x) * WIDTH / dragging.canvas.clientWidth;
    state.y += (event.clientY - dragging.y) * HEIGHT / dragging.canvas.clientHeight;
    dragging.x = event.clientX;
    dragging.y = event.clientY;
    draw(dragging.form);
  });
  document.addEventListener("pointerup", () => { dragging = null; });
  document.addEventListener("pointercancel", () => { dragging = null; });
  document.addEventListener("keydown", (event) => {
    if (!event.target.matches("[data-portrait-canvas]") || !event.key.startsWith("Arrow")) return;
    const form = event.target.closest("[data-portrait-form]");
    const state = states.get(form);
    if (!state?.image) return;
    event.preventDefault();
    const step = event.shiftKey ? 60 : 20;
    if (event.key === "ArrowLeft") state.x -= step;
    if (event.key === "ArrowRight") state.x += step;
    if (event.key === "ArrowUp") state.y -= step;
    if (event.key === "ArrowDown") state.y += step;
    draw(form);
  });

  // Convert the visible preview before the submission guard locks the form.
  window.addEventListener("submit", (event) => {
    const form = event.target.closest("[data-portrait-form]");
    if (!form) return;
    const state = states.get(form);
    if (!state?.image) { event.preventDefault(); status(form, "Escolha uma imagem e aguarde a prévia."); return; }
    const dataUrl = form.querySelector("[data-portrait-canvas]").toDataURL("image/jpeg", 0.9);
    const binary = atob(dataUrl.split(",")[1]);
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index++) bytes[index] = binary.charCodeAt(index);
    const cropped = new File([bytes], "retrato-recortado.jpg", { type: "image/jpeg" });
    if (cropped.size > MAX_UPLOAD) { event.preventDefault(); status(form, "O recorte excedeu 5 MB. Use outra imagem."); return; }
    const transfer = new DataTransfer();
    transfer.items.add(cropped);
    form.querySelector("[data-portrait-file]").files = transfer.files;
  }, true);
}
