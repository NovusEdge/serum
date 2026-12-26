export interface KeyLike {
  key: string;
  ctrlKey: boolean;
  metaKey: boolean;
  altKey: boolean;
  target: { tagName?: string; isContentEditable?: boolean } | null;
}

const FORM_TAGS = new Set(["INPUT", "SELECT", "TEXTAREA"]);

export function stepFor(e: KeyLike): -1 | 0 | 1 {
  if (e.ctrlKey || e.metaKey || e.altKey) return 0;
  if (e.target && (FORM_TAGS.has(e.target.tagName ?? "") || e.target.isContentEditable)) return 0;
  if (e.key === "j" || e.key === "ArrowDown") return 1;
  if (e.key === "k" || e.key === "ArrowUp") return -1;
  return 0;
}

export function nextId(order: readonly string[], current: string, step: -1 | 1): string {
  const i = order.indexOf(current);
  if (i < 0) return order[0]!;
  return order[(i + step + order.length) % order.length]!;
}
