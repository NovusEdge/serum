import type { Index, IndexEntry } from "./types.ts";

export interface Group {
  label: string;
  entries: IndexEntry[];
}

const CATEGORIES: [string, string][] = [
  ["showpiece", "showpieces"], ["background", "backgrounds"], ["texture", "textures and noise"], ["pattern", "patterns"], ["ui", "ui elements"],
];

/** Rail order: the interactive shaders once at the top, then every other shader by category. */
export function railGroups(index: Index): Group[] {
  const rest = index.shaders.filter((e) => !e.interactive);
  const groups = [
    { label: "interactive", entries: index.shaders.filter((e) => e.interactive) },
    ...CATEGORIES.map(([category, label]) => ({ label, entries: rest.filter((e) => e.category === category) })),
  ];
  const other = rest.filter((e) => !CATEGORIES.some(([c]) => c === e.category));
  return other.length ? [...groups, { label: "other", entries: other }] : groups;
}

export function featuredId(index: Index, now: Date): string {
  const showpieces = index.shaders.filter((e) => e.tier === "showpiece").map((e) => e.id).sort();
  if (showpieces.length === 0) return index.shaders[0]!.id;
  return showpieces[Math.floor(now.getTime() / 86_400_000) % showpieces.length]!;
}
