import { Audio, Video } from "@remotion/media";
import type { CSSProperties, ReactNode } from "react";
import { AbsoluteFill, Easing, Img, Sequence, interpolate, random, staticFile, useCurrentFrame } from "remotion";
import index from "../public/loops/index.json";
import { B, REEL, beat, cursorAt } from "./timeline";

const GROUND = "#0a0a0a";
const INK = "#f2f2f2";
const RED = "#ff2d43";
const MARGIN = 120;

const FONTS = `
@font-face { font-family: mono; src: url("${staticFile("fonts/OpenMono-Regular.woff2")}") format("woff2"); font-weight: 400; }
@font-face { font-family: cond; src: url("${staticFile("fonts/OpenMono-CondensedBold.woff2")}") format("woff2"); font-weight: 700; }
`;

// Phosphor treatment for type on black: a tight core glow and a wide bloom, both in the accent.
const GLOW = `0 0 6px ${RED}cc, 0 0 28px ${RED}99, 0 0 90px ${RED}55`;
const BACKDROP = `radial-gradient(ellipse 70% 60% at 50% 50%, #2a070c 0%, ${GROUND} 70%)`;

const expoOut = Easing.bezier(0.16, 1, 0.3, 1);
const expoIn = Easing.bezier(0.7, 0, 0.84, 0);
const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

const shaderName = new Map(index.shaders.map((s) => [s.id, s.name]));
const len = (from: number, to: number) => beat(to) - beat(from);

const word: CSSProperties = { fontFamily: "cond", fontWeight: 700, textTransform: "uppercase", color: RED, textShadow: GLOW, lineHeight: 0.88, whiteSpace: "nowrap" };

/**
 * Lands at frame `at` (relative to its Sequence): 5 frames from 125% scale and 10 px blur, then a
 * slow 3% drift so a held word never sits dead still. With `out`, it stretches and blurs away over
 * 4 frames ending there.
 */
function Slam({ at = 0, out, children, style, origin = "left center" }: { at?: number; out?: number; children: ReactNode; style?: CSSProperties; origin?: string }) {
  const f = useCurrentFrame();
  if (f < at) return null;
  const land = interpolate(f, [at, at + 5], [0, 1], { ...clamp, easing: expoOut });
  const drift = interpolate(f, [at + 5, at + 90], [0, 0.03], clamp);
  const leave = out === undefined ? 0 : interpolate(f, [out - 4, out], [0, 1], { ...clamp, easing: expoIn });
  const scale = 1.25 - 0.25 * land + drift;
  return (
    <div
      style={{
        ...style,
        transformOrigin: origin,
        transform: `scale(${scale * (1 + 0.6 * leave)}, ${scale * (1 - 0.3 * leave)})`,
        filter: `blur(${10 * (1 - land) + 14 * leave}px)`,
        opacity: Math.min(1, (f - at + 1) / 2) * (1 - leave),
      }}
    >
      {children}
    </div>
  );
}

function Clip({ name, from = 0, style }: { name: string; from?: number; style?: CSSProperties }) {
  return <Video src={staticFile(`clips/${name}.mp4`)} trimBefore={from} muted objectFit="cover" style={{ width: "100%", height: "100%", ...style }} />;
}

/** Footage punches in from 106% over its first beat, so every cut lands with movement. */
function Punch({ children }: { children: ReactNode }) {
  const s = interpolate(useCurrentFrame(), [0, beat(1)], [1.06, 1], { ...clamp, easing: expoOut });
  return <AbsoluteFill style={{ transform: `scale(${s})` }}>{children}</AbsoluteFill>;
}

function Stamp({ children }: { children: ReactNode }) {
  const f = useCurrentFrame();
  const s = interpolate(f, [0, 3], [1.3, 1], { ...clamp, easing: expoOut });
  return (
    <div
      style={{
        position: "absolute",
        left: 72,
        bottom: 72,
        background: RED,
        color: GROUND,
        fontFamily: "cond",
        fontWeight: 700,
        fontSize: 44,
        letterSpacing: "0.04em",
        textTransform: "uppercase",
        padding: "6px 18px 2px",
        boxShadow: `0 0 30px ${RED}88`,
        transformOrigin: "left bottom",
        transform: `scale(${s})`,
      }}
    >
      {children}
    </div>
  );
}

function Stack({ lines, size, top }: { lines: { text: string; at: number }[]; size: number; top: number }) {
  return (
    <div style={{ position: "absolute", left: MARGIN, top }}>
      {lines.map(({ text, at }) => (
        <Slam key={text} at={at} style={{ ...word, fontSize: size }}>
          {text}
        </Slam>
      ))}
    </div>
  );
}

function Title() {
  const f = useCurrentFrame();
  const line = interpolate(f, [0, beat(1)], [0, 1], { ...clamp, easing: expoOut });
  const out = len(B.title, B.reel) - 2;
  const words = ["shaders", "for", "blood"];
  return (
    <AbsoluteFill style={{ background: BACKDROP }}>
      {f < beat(1) + 2 && (
        <div style={{ position: "absolute", left: MARGIN, top: 539, height: 3, width: 1680 * line, background: RED, boxShadow: GLOW }} />
      )}
      <div style={{ position: "absolute", left: MARGIN, top: (1080 - 3 * 300 * 0.88) / 2 }}>
        {words.map((w, i) => (
          <Slam key={w} at={beat(1 + i)} out={out} style={{ ...word, fontSize: 300 }}>
            {w}
          </Slam>
        ))}
      </div>
    </AbsoluteFill>
  );
}

function Reel() {
  return (
    <>
      {REEL.map((id, i) => (
        <Sequence key={id} from={beat(B.reel + i) - beat(B.reel)} durationInFrames={len(B.reel + i, B.reel + i + 1)}>
          <Punch>
            <Clip name={`reel-${id}`} />
          </Punch>
          <Stamp>{shaderName.get(id)}</Stamp>
        </Sequence>
      ))}
    </>
  );
}

const COLS = 10;
const CELL_W = 192;
const CELL_H = 108;
const GRID_TOP = (1080 - 7 * CELL_H) / 2;

function Count() {
  const f = useCurrentFrame();
  const fill = len(B.count, B.countLands);
  const reveal = len(B.count, B.countLands + 2);
  const n = Math.round(70 * interpolate(f, [0, fill], [0, 1], { ...clamp, easing: Easing.bezier(0.33, 0, 0.2, 1) }));
  const dim = interpolate(f, [reveal, reveal + 6], [0.72, 0], clamp);
  const numberOut = interpolate(f, [reveal - 2, reveal + 4], [1, 0], clamp);
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      {index.shaders.map((s, i) => {
        // Each cell switches on at its own seeded frame, so the grid fills in step with the count.
        const on = Math.floor(random(`cell-${s.id}`) * fill);
        if (f < on) return null;
        const style: CSSProperties = {
          position: "absolute",
          left: (i % COLS) * CELL_W,
          top: GRID_TOP + Math.floor(i / COLS) * CELL_H,
          width: CELL_W,
          height: CELL_H,
          objectFit: "cover",
          opacity: Math.min(1, (f - on + 1) / 3),
        };
        if (s.period === null) return <Img key={s.id} src={staticFile(`loops/${s.id}.png`)} style={style} />;
        return (
          <div key={s.id} style={style}>
            <Video src={staticFile(`loops/${s.id}.mp4`)} loop muted objectFit="cover" style={{ width: "100%", height: "100%" }} />
          </div>
        );
      })}
      <AbsoluteFill style={{ background: GROUND, opacity: dim }} />
      <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", opacity: numberOut }}>
        <div style={{ ...word, fontSize: 560, lineHeight: 0.8, fontVariantNumeric: "tabular-nums" }}>{String(n).padStart(2, "0")}</div>
        <div style={{ height: 40 }} />
        <Slam at={fill} origin="center" style={{ ...word, fontSize: 110, letterSpacing: "0.12em" }}>
          shaders
        </Slam>
      </AbsoluteFill>
    </AbsoluteFill>
  );
}

function Words({ lines, size = 230 }: { lines: string[]; size?: number }) {
  const top = (1080 - lines.length * size * 0.88) / 2;
  return (
    <AbsoluteFill style={{ background: BACKDROP }}>
      <Stack lines={lines.map((text, i) => ({ text, at: beat(i) }))} size={size} top={top} />
    </AbsoluteFill>
  );
}

function Cursor({ x, y }: { x: number; y: number }) {
  return (
    <svg width={52} height={52} viewBox="0 0 24 24" style={{ position: "absolute", left: x - (5 * 52) / 24, top: y - (3 * 52) / 24 }}>
      <path d="M5 3 L5 19 L9.5 15 L12.5 21.5 L15 20.4 L12 14 L18 14 Z" fill={INK} stroke={GROUND} strokeWidth={1.4} strokeLinejoin="round" />
    </svg>
  );
}

function PointerShot({ id }: { id: string }) {
  const f = useCurrentFrame();
  const [x, y] = cursorAt(id, f);
  return (
    <AbsoluteFill>
      <Punch>
        <Clip name={`pointer-${id}`} />
      </Punch>
      <Cursor x={x * 1920} y={y * 1080} />
      <Stamp>{shaderName.get(id)}</Stamp>
    </AbsoluteFill>
  );
}

const SNIPPET = ['let sh = serum.load("caustic_pool")?', "let vals = shader.default_values(sh.schema())"];
// Fits the 46-character second line at 44 px Open Mono (0.6 em advance) plus a 72 px margin each side.
const CODE_COLUMN = 1360;

function Code() {
  const f = useCurrentFrame();
  // Three characters a frame: both lines are in within a second, then the code holds for reading.
  let left = Math.max(0, f - 4) * 3;
  const lines = SNIPPET.map((line) => {
    const shown = line.slice(0, Math.max(0, left));
    left -= line.length;
    return shown;
  });
  const typing = left < 0;
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      <div style={{ position: "absolute", right: 0, top: 0, width: 1920 - CODE_COLUMN, height: 1080 }}>
        <Punch>
          <Clip name="code-caustic_pool" />
        </Punch>
      </div>
      <div style={{ position: "absolute", left: 72, top: 460, fontFamily: "mono", fontSize: 44, lineHeight: 1.7, color: INK, whiteSpace: "pre" }}>
        {lines.map((l, i) => (
          <div key={i}>
            {l}
            {typing && l.length > 0 && l.length < SNIPPET[i].length && <span style={{ color: RED }}>▌</span>}
          </div>
        ))}
      </div>
    </AbsoluteFill>
  );
}

function End() {
  const f = useCurrentFrame();
  const url = "blshaders.khimani.dev";
  const typed = url.slice(0, Math.max(0, (f - beat(1)) * 2));
  return (
    <AbsoluteFill style={{ background: BACKDROP }}>
      <div style={{ position: "absolute", left: MARGIN, top: 300 }}>
        <Slam style={{ ...word, fontSize: 300, textTransform: "none" }}>serum</Slam>
        <div style={{ fontFamily: "mono", fontSize: 54, color: INK, marginTop: 48, height: 64 }}>{typed}</div>
        <Slam at={beat(2)} style={{ fontFamily: "cond", fontWeight: 700, fontSize: 40, letterSpacing: "0.1em", color: RED, textShadow: GLOW, marginTop: 24, textTransform: "uppercase" }}>
          v0.1.0 · WGSL shaders for Blood
        </Slam>
      </div>
    </AbsoluteFill>
  );
}

const at = (from: number, to: number, node: ReactNode) => (
  <Sequence from={beat(from)} durationInFrames={len(from, to)}>
    {node}
  </Sequence>
);

export const Release = () => (
  <AbsoluteFill style={{ background: GROUND }}>
    <style>{FONTS}</style>
    <Audio src={staticFile("score.wav")} />
    {at(B.title, B.reel, <Title />)}
    {at(B.reel, B.count, <Reel />)}
    {at(B.count, B.live, <Count />)}
    {at(B.live, B.lens, <Words lines={["live"]} size={300} />)}
    {at(B.lens, B.cursorWords, <PointerShot id="gravity_lens" />)}
    {at(B.cursorWords, B.prism, <Words lines={["follows", "your cursor"]} />)}
    {at(B.prism, B.code, <PointerShot id="prism_beam" />)}
    {at(B.code, B.twoLines, <Code />)}
    {at(B.twoLines, B.end, <Words lines={["two lines", "of blood"]} />)}
    {at(B.end, B.out, <End />)}
  </AbsoluteFill>
);
