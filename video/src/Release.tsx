import { Audio, Video } from "@remotion/media";
import type { CSSProperties, ReactNode } from "react";
import { AbsoluteFill, Easing, Img, Sequence, interpolate, staticFile, useCurrentFrame } from "remotion";
import index from "../public/loops/index.json";
import {
  CODE_AT,
  CODE_CLIP_FRAMES,
  END_AT,
  OPEN,
  POINTER_AT,
  POINTER_CLIP_FRAMES,
  REEL,
  REEL_AT,
  REEL_CUT,
  WALL_AT,
  WALL_FOCUS,
  WALL_FRAMES,
  cursorAt,
} from "./timeline";

const GROUND = "#0a0a0a";
const INK = "#f2f2f2";
const INK_2 = "#a3a3a3";
const RED = "#dc1f3a";
const MARGIN = 72;
const STRIP = 80;


const FONTS = `
@font-face { font-family: mono; src: url("${staticFile("fonts/OpenMono-Regular.woff2")}") format("woff2"); font-weight: 400; }
@font-face { font-family: cond; src: url("${staticFile("fonts/OpenMono-CondensedMedium.woff2")}") format("woff2"); font-weight: 500; }
@font-face { font-family: cond; src: url("${staticFile("fonts/OpenMono-CondensedBold.woff2")}") format("woff2"); font-weight: 700; }
`;

const revealEase = Easing.bezier(0.16, 1, 0.3, 1);
const pullEase = Easing.bezier(0.76, 0, 0.24, 1);

const label: CSSProperties = { fontFamily: "cond", fontWeight: 500, fontSize: 28, letterSpacing: "0.08em", textTransform: "uppercase" };
const title: CSSProperties = { fontFamily: "cond", fontWeight: 700, fontSize: 96, lineHeight: 1, color: INK, margin: 0 };

const shaderName = new Map(index.shaders.map((s) => [s.id, s.name]));
const shaderCategory = new Map(index.shaders.map((s) => [s.id, s.category]));

/** Opacity and a 24 px rise over 18 frames from `at`; the text is still once it can be read. */
function Reveal({ at, children, style }: { at: number; children: ReactNode; style?: CSSProperties }) {
  const p = interpolate(useCurrentFrame(), [at, at + 18], [0, 1], { easing: revealEase, extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return <div style={{ ...style, opacity: p, transform: `translateY(${(1 - p) * 24}px)` }}>{children}</div>;
}

function Clip({ name, style }: { name: string; style?: CSSProperties }) {
  return <Video src={staticFile(`clips/${name}.mp4`)} muted objectFit="cover" style={{ width: "100%", height: "100%", ...style }} />;
}

function Strip({ left, right, rightColor = INK_2 }: { left: ReactNode; right?: ReactNode; rightColor?: string }) {
  return (
    <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, height: STRIP, background: GROUND, display: "flex", alignItems: "center", justifyContent: "space-between", padding: `0 ${MARGIN}px` }}>
      <div style={{ ...label, color: INK }}>{left}</div>
      <div style={{ ...label, color: rightColor }}>{right}</div>
    </div>
  );
}

function Open() {
  return (
    <AbsoluteFill>
      <Clip name="open-ink_bloom" />
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, height: STRIP, background: GROUND }}>
        <Reveal at={24} style={{ fontFamily: "cond", fontWeight: 700, fontSize: 56, color: INK, lineHeight: `${STRIP}px`, paddingLeft: MARGIN }}>
          serum
        </Reveal>
      </div>
    </AbsoluteFill>
  );
}

function Reel() {
  return (
    <>
      {REEL.map((id, i) => (
        <Sequence key={id} from={i * REEL_CUT} durationInFrames={REEL_CUT}>
          <AbsoluteFill>
            <Clip name={`reel-${id}`} />
            <Strip left={shaderName.get(id)} right={shaderCategory.get(id)} />
          </AbsoluteFill>
        </Sequence>
      ))}
    </>
  );
}

const COLS = 10;
const CELL_W = 192;
const CELL_H = 108;
const WALL_H = 7 * CELL_H;

function Wall() {
  const frame = useCurrentFrame();
  const focus = index.shaders.findIndex((s) => s.id === WALL_FOCUS);
  const cellX = (focus % COLS) * CELL_W;
  const cellY = Math.floor(focus / COLS) * CELL_H;
  const p = interpolate(frame, [0, 60], [0, 1], { easing: pullEase, extrapolateRight: "clamp" });
  // Scale falls geometrically, so the pull reads at an even pace instead of rushing the last 2x.
  const scale = Math.pow(COLS, 1 - p);
  // The focus cell's corner travels from the frame's corner to its grid slot, in step with the scale.
  const k = (COLS - scale) / (COLS - 1);
  const tx = cellX * k - cellX * scale;
  const ty = cellY * k - cellY * scale;
  const band = interpolate(frame, [0, 60], [0, 1080 - WALL_H], { easing: pullEase, extrapolateRight: "clamp" });
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      <div style={{ position: "absolute", left: 0, top: 0, width: COLS * CELL_W, height: WALL_H, transformOrigin: "0 0", transform: `translate(${tx}px, ${ty}px) scale(${scale})` }}>
        {index.shaders.map((s, i) => {
          const style: CSSProperties = { position: "absolute", left: (i % COLS) * CELL_W, top: Math.floor(i / COLS) * CELL_H, width: CELL_W, height: CELL_H, objectFit: "cover" };
          if (s.id === WALL_FOCUS) {
            return (
              <div key={s.id} style={style}>
                <Video src={staticFile(`clips/reel-${WALL_FOCUS}.mp4`)} trimBefore={REEL_CUT} muted objectFit="cover" style={{ width: "100%", height: "100%" }} />
              </div>
            );
          }
          if (s.period === null) return <Img key={s.id} src={staticFile(`loops/${s.id}.png`)} style={style} />;
          return (
            <div key={s.id} style={style}>
              <Video src={staticFile(`loops/${s.id}.mp4`)} loop muted objectFit="cover" style={{ width: "100%", height: "100%" }} />
            </div>
          );
        })}
      </div>
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, height: band, background: GROUND, overflow: "hidden" }}>
        <div style={{ position: "absolute", left: MARGIN, top: 64 }}>
          <Reveal at={60}>
            <h1 style={title}>70 shaders. All original.</h1>
          </Reveal>
          <Reveal at={68} style={{ ...label, color: INK_2, marginTop: 28 }}>
            Every one renders the same on GPU and CPU
          </Reveal>
        </div>
      </div>
    </AbsoluteFill>
  );
}

function Cursor({ x, y }: { x: number; y: number }) {
  return (
    <svg width={44} height={44} viewBox="0 0 24 24" style={{ position: "absolute", left: x - (5 * 44) / 24, top: y - (3 * 44) / 24 }}>
      <path d="M5 3 L5 19 L9.5 15 L12.5 21.5 L15 20.4 L12 14 L18 14 Z" fill={INK} stroke={GROUND} strokeWidth={1.4} strokeLinejoin="round" />
    </svg>
  );
}

function PointerShot({ id }: { id: string }) {
  const frame = useCurrentFrame();
  const [x, y] = cursorAt(id, frame, POINTER_CLIP_FRAMES);
  return (
    <AbsoluteFill>
      <Clip name={`pointer-${id}`} />
      <Cursor x={x * 1920} y={y * 1080} />
      <Strip left={shaderName.get(id)} right="12 of 70 follow the pointer" rightColor={RED} />
    </AbsoluteFill>
  );
}

// Wide enough for the 46-character second line at 32 px Open Mono (0.6 em advance) plus margins.
const CODE_COLUMN = 1080;
const SNIPPET = ['let sh = serum.load("caustic_pool")?', "let vals = shader.default_values(sh.schema())"];

function Code() {
  const frame = useCurrentFrame();
  const typed = Math.max(0, frame - 15);
  let left = typed;
  const lines = SNIPPET.map((line) => {
    const shown = line.slice(0, Math.max(0, left));
    left -= line.length + 6;
    return shown;
  });
  const caretOn = Math.floor(frame / 15) % 2 === 0;
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      <div style={{ position: "absolute", right: 0, top: 0, width: 1920 - CODE_COLUMN, height: 1080 }}>
        <Clip name="code-caustic_pool" />
      </div>
      <div style={{ position: "absolute", left: MARGIN, top: 380, width: CODE_COLUMN - 2 * MARGIN }}>
        <Reveal at={0}>
          <h1 style={title}>Two lines of Blood.</h1>
        </Reveal>
        <div style={{ marginTop: 64, fontFamily: "mono", fontSize: 32, lineHeight: 1.6, color: INK, whiteSpace: "pre" }}>
          {lines.map((l, i) => (
            <div key={i}>
              {l}
              {(i === lines.findLastIndex((x) => x.length > 0) || (i === 0 && typed === 0)) && <span style={{ color: RED, opacity: caretOn ? 1 : 0 }}>▌</span>}
            </div>
          ))}
        </div>
      </div>
    </AbsoluteFill>
  );
}

function End() {
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      <div style={{ position: "absolute", left: 2 * 160, top: 330 }}>
        <Reveal at={0} style={{ fontFamily: "cond", fontWeight: 700, fontSize: 220, lineHeight: 0.9, color: INK }}>
          serum
        </Reveal>
        <Reveal at={8} style={{ ...label, fontSize: 36, color: INK_2, marginTop: 40 }}>
          WGSL shaders for Blood · v0.1.0
        </Reveal>
        <Reveal at={16} style={{ fontFamily: "mono", fontSize: 40, color: RED, marginTop: 20 }}>
          blshaders.khimani.dev
        </Reveal>
      </div>
    </AbsoluteFill>
  );
}

export const Release = () => (
  <AbsoluteFill style={{ background: GROUND }}>
    <style>{FONTS}</style>
    <Audio src={staticFile("score.wav")} />
    <Sequence durationInFrames={OPEN}>
      <Open />
    </Sequence>
    <Sequence from={REEL_AT} durationInFrames={WALL_AT - REEL_AT}>
      <Reel />
    </Sequence>
    <Sequence from={WALL_AT} durationInFrames={WALL_FRAMES}>
      <Wall />
    </Sequence>
    <Sequence from={POINTER_AT} durationInFrames={POINTER_CLIP_FRAMES}>
      <PointerShot id="gravity_lens" />
    </Sequence>
    <Sequence from={POINTER_AT + POINTER_CLIP_FRAMES} durationInFrames={POINTER_CLIP_FRAMES}>
      <PointerShot id="prism_beam" />
    </Sequence>
    <Sequence from={CODE_AT} durationInFrames={CODE_CLIP_FRAMES}>
      <Code />
    </Sequence>
    <Sequence from={END_AT}>
      <End />
    </Sequence>
  </AbsoluteFill>
);
