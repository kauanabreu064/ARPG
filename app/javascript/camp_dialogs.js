// Janelas compactas do acampamento (atributos, habitantes e cadastro). Delegação no documento:
// funciona na página própria e no painel do acampamento dentro da ficha, que troca o HTML.
document.addEventListener("click", (event) => {
  const opener = event.target.closest("[data-camp-dialog-open]");
  if (opener) {
    const dialog = document.getElementById(opener.dataset.campDialogOpen);
    if (dialog && !dialog.open) {
      dialog.showModal();
      dialog.querySelector("input:not([type=hidden]), textarea")?.focus({ preventScroll: true });
    }
    return;
  }
  if (event.target.closest("[data-camp-dialog-close]")) {
    event.target.closest("dialog")?.close();
    return;
  }
  // Clique no fundo escurecido fecha a janela.
  if (event.target instanceof HTMLDialogElement && event.target.classList.contains("camp-dialog")) event.target.close();
});
