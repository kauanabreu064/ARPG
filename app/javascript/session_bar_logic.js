// Lógica pura do painel compacto de recursos: lê números do texto da ficha e decide quando houve mudança real.
export function firstNumber(text) {
  const match = String(text ?? "").match(/-?\d+/);
  return match ? Number(match[0]) : null;
}

// "up" | "down" | null — null quando um dos lados é desconhecido (ex.: primeira leitura) ou o valor é igual.
export function changeKind(previous, next) {
  if (previous === null || previous === undefined || next === null || next === undefined) return null;
  return next > previous ? "up" : next < previous ? "down" : null;
}

export function pressureTier(value) {
  const v = Number(value) || 0;
  return v >= 10 ? 4 : v >= 7 ? 3 : v >= 4 ? 2 : 1;
}

// Duração única (ms) das reações do painel; o CSS usa as mesmas variáveis (--bar-fx).
export const BAR_FX_MS = 480;
