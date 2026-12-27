import type { Index, IndexEntry } from "./types.ts";

export interface Group {
  label: string;
  entries: IndexEntry[];
}

const CATEGORIES: [string, string][] = [
  ["showpiece", "showpieces"], ["background", "backgrounds"], ["texture", "textures and noise"], ["pattern", "patterns"], ["ui", "ui elements"],
];

// Hand-picked, in display order: the strongest shaders, so a visitor sees them before scrolling.
// An id missing from the index (renamed or cut) is skipped.
export const FEATURED = [
  "liquid_chrome",
  "mesh_gradient",
  "ink_bloom",
  "fluted_glass",
  "gravity_lens",
  "dither_landscape",
  "caustic_pool",
  "jellyfish_drift",
  "prism_beam",
  "smoke_ring",
  "desert_dunes",
  "grass_ball",
];

/** Rail order: featured first, then interactive, then by category; every shader is listed once. */
export function railGroups(index: Index, featured: readonly string[] = FEATURED): Group[] {
  const byId = new Map(index.shaders.map((e) => [e.id, e]));
  const picks = featured.flatMap((id) => byId.get(id) ?? []);
  const notPicked = index.shaders.filter((e) => !picks.includes(e));
  const rest = notPicked.filter((e) => !e.interactive);
  const groups = [
    { label: "featured", entries: picks },
    { label: "interactive", entries: notPicked.filter((e) => e.interactive) },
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
