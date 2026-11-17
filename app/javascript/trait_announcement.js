// Frase única para o leitor de tela quando Características mudam de situação na criação da ficha.
function list(names) {
  const clean = names.filter(Boolean);
  if (clean.length <= 3) return clean.join(", ");
  return clean.slice(0, 3).join(", ") + " e mais " + (clean.length - 3);
}

export function traitAnnouncement(unlocked, locked) {
  const parts = [];
  if (unlocked.filter(Boolean).length) parts.push((unlocked.length === 1 ? "Característica disponível: " : "Características disponíveis: ") + list(unlocked) + ".");
  if (locked.filter(Boolean).length) parts.push((locked.length === 1 ? "Característica indisponível: " : "Características indisponíveis: ") + list(locked) + ".");
  return parts.join(" ");
}
