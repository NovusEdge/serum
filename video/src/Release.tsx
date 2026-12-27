import { Audio, Video } from "@remotion/media";
import type { CSSProperties, ReactNode } from "react";
import { AbsoluteFill, Easing, Img, Sequence, interpolate, random, staticFile, useCurrentFrame } from "remotion";
import index from "../public/loops/index.json";
import { B, OPEN, REEL_SHOTS, beat, cursorAt } from "./timeline";

const GROUND = "#0a0a0a";
const INK = "#f2f2f2";
const INK_2 = "#a2a2a2";
const RED = "#dc1f3a";
const EDGE = 72;

const FONTS = `
@font-face { font-family: mono; src: url("${staticFile("fonts/OpenMono-Regular.woff2")}") format("woff2"); font-weight: 400; }
@font-face { font-family: mono; src: url("${staticFile("fonts/OpenMono-Medium.woff2")}") format("woff2"); font-weight: 500; }
@font-face { font-family: cond; src: url("${staticFile("fonts/OpenMono-CondensedBold.woff2")}") format("woff2"); font-weight: 700; }
`;

const expoOut = Easing.bezier(0.16, 1, 0.3, 1);
const expoIn = Easing.bezier(0.7, 0, 0.84, 0);
const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

const len = (from: number, to: number) => beat(to) - beat(from);
const interactive = index.shaders.filter((s) => s.interactive).length;

const display: CSSProperties = { fontFamily: "cond", fontWeight: 700, lineHeight: 0.8, letterSpacing: "-0.02em", whiteSpace: "nowrap" };
const text: CSSProperties = { fontFamily: "mono", fontWeight: 500, whiteSpace: "pre" };
const stamp: CSSProperties = { ...text, background: RED, color: "#fff", padding: "0 0.4em" };
const panel: CSSProperties = { ...text, background: GROUND, borderLeft: `8px solid ${RED}`, color: INK_2 };

function Clip({ name, rate }: { name: string; rate?: number }) {
  return <Video src={staticFile(`clips/${name}.mp4`)} playbackRate={rate} muted objectFit="cover" style={{ width: "100%", height: "100%" }} />;
}

/** Footage settles from 106% over its first beat, so every cut lands with movement. */
function Punch({ children }: { children: ReactNode }) {
  const s = interpolate(useCurrentFrame(), [0, beat(1)], [1.06, 1], { ...clamp, easing: expoOut });
  return <AbsoluteFill style={{ transform: `scale(${s})` }}>{children}</AbsoluteFill>;
}

/** Every caption and stamp enters the same way: printed left to right over 4 frames from frame `at`. */
function Wipe({ at = 0, children, style }: { at?: number; children: ReactNode; style?: CSSProperties }) {
  const f = useCurrentFrame();
  const hidden = 100 - 100 * interpolate(f, [at, at + 4], [0, 1], { ...clamp, easing: expoOut });
  return <div style={{ ...style, visibility: f < at ? "hidden" : "visible", clipPath: `inset(0 ${hidden}% 0 0)` }}>{children}</div>;
}

/**
 * A display word cut out of the ground, so the footage behind plays inside the letters. `swell` is
 * a stroke width in px: growing it past the frame floods the whole picture with the footage. `open`
 * drops the cut-out and shows the footage whole without remounting it.
 */
function Window({
  footage,
  word,
  size,
  swell = 0,
  open = false,
  below,
  children,
}: {
  footage: ReactNode;
  word: (mask: boolean) => ReactNode;
  size: number;
  swell?: number;
  open?: boolean;
  below?: ReactNode;
  children?: ReactNode;
}) {
  const pop = interpolate(useCurrentFrame(), [0, 5], [1.05, 1], { ...clamp, easing: expoOut });
  // Laid out twice so the ink captions sit under the word without becoming windows themselves.
  const layout = (mask: boolean) => (
    <AbsoluteFill style={{ alignItems: "center", justifyContent: "center" }}>
      <div style={{ transform: `scale(${pop})` }}>
        <div style={{ ...display, fontSize: size, color: mask ? "#fff" : "transparent", WebkitTextStroke: mask ? `${swell}px #fff` : undefined, paintOrder: "stroke" }}>
          {word(mask)}
        </div>
        <div style={{ visibility: mask ? "hidden" : "visible" }}>{below}</div>
      </div>
    </AbsoluteFill>
  );
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      <AbsoluteFill style={{ isolation: "isolate" }}>
        {/* With no backdrop, a gap in the footage shows the multiply layer's letters as white. */}
        <AbsoluteFill style={{ background: GROUND }} />
        <AbsoluteFill>{footage}</AbsoluteFill>
        {!open && <AbsoluteFill style={{ background: "#000", mixBlendMode: "multiply" }}>{layout(true)}</AbsoluteFill>}
        {/* Multiply leaves pure black around the letters; this lifts it back to the ground colour. */}
        {!open && <AbsoluteFill style={{ background: GROUND, mixBlendMode: "lighten" }} />}
      </AbsoluteFill>
      {!open && layout(false)}
      {children}
    </AbsoluteFill>
  );
}

/** Stroke width that floods the frame over the 5 frames before `end`. */
function useSwell(end: number, reach: number) {
  return interpolate(useCurrentFrame(), [end - 5, end], [0, reach], { ...clamp, easing: expoIn });
}

function Open() {
  const total = len(B.open, B.reel);
  const swell = useSwell(total, 900);
  return (
    <Window
      size={480}
      swell={swell}
      word={() => "SHADERS"}
      footage={OPEN.map((id, i) => (
        <Sequence key={id} from={beat(i)} durationInFrames={i === OPEN.length - 1 ? total - beat(i) : len(i, i + 1)}>
          <Punch>
            <Clip name={`reel-${id}`} />
          </Punch>
        </Sequence>
      ))}
      below={
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginTop: 36, opacity: swell > 0 ? 0 : 1 }}>
          <Wipe at={beat(B.forBlood)} style={{ ...text, fontSize: 72, color: INK }}>
            for Blood
          </Wipe>
          <Wipe at={beat(B.forBlood + 1)} style={{ ...stamp, fontSize: 48 }}>
            serum v0.1.0
          </Wipe>
        </div>
      }
    />
  );
}

function LoadCall({ id }: { id: string }) {
  return (
    <div style={{ ...panel, position: "absolute", left: EDGE, bottom: EDGE, fontSize: 40, padding: "14px 28px" }}>
      serum.load("<span style={{ color: INK }}>{id}</span>")
    </div>
  );
}

function Reel() {
  const f = useCurrentFrame();
  const shot = REEL_SHOTS.findLastIndex((_, i) => f >= beat(i));
  return (
    <AbsoluteFill>
      {REEL_SHOTS.map((id, i) => (
        <Sequence key={id} from={beat(i)} durationInFrames={len(i, i + 1)}>
          <Punch>
            <Clip name={`reel-${id}`} />
          </Punch>
        </Sequence>
      ))}
      <LoadCall id={REEL_SHOTS[shot]} />
    </AbsoluteFill>
  );
}

const COLS = 10;
const CELL_W = 192;
const CELL_H = 108;
const ROWS = Math.ceil(index.shaders.length / COLS);
const GRID_TOP = (1080 - ROWS * CELL_H) / 2;

function Grid({ fill, dimAt }: { fill: number; dimAt: number }) {
  const f = useCurrentFrame();
  const dim = interpolate(f, [dimAt, dimAt + 4], [1, 0.16], clamp);
  return (
    <AbsoluteFill>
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
          opacity: s.interactive ? 1 : dim,
        };
        if (s.period === null) return <Img key={s.id} src={staticFile(`loops/${s.id}.png`)} style={style} />;
        return (
          <div key={s.id} style={style}>
            <Video src={staticFile(`loops/${s.id}.mp4`)} loop muted objectFit="cover" style={{ width: "100%", height: "100%" }} />
          </div>
        );
      })}
    </AbsoluteFill>
  );
}

function Count() {
  const f = useCurrentFrame();
  const lands = len(B.count, B.countLands);
  const lifts = len(B.count, B.grid);
  const dimAt = len(B.count, B.interactive);
  const n = Math.round(index.shaders.length * interpolate(f, [0, lands], [0, 1], { ...clamp, easing: Easing.bezier(0.33, 0, 0.2, 1) }));
  const swell = useSwell(lifts, 1500);
  const band = (1080 - ROWS * CELL_H) / 2;
  return (
    <Window
      size={860}
      swell={swell}
      open={f >= lifts}
      word={() => String(n).padStart(2, "0")}
      footage={
        <>
          {/* Cells not yet on leave the digits a readable grey while the count runs. */}
          {f < lifts && <div style={{ position: "absolute", top: GRID_TOP, width: "100%", height: ROWS * CELL_H, background: "#2a2a2a" }} />}
          <Grid fill={lands} dimAt={dimAt} />
        </>
      }
      below={
        <Wipe at={lands} style={{ ...text, fontSize: 64, color: INK, textAlign: "center", marginTop: 28, opacity: swell > 0 ? 0 : 1 }}>
          shaders
        </Wipe>
      }
    >
      {f >= lifts && (
        <div style={{ position: "absolute", left: EDGE, bottom: 0, height: band, display: "flex", alignItems: "center", gap: 32, ...text, fontSize: 48, color: INK }}>
          <div>{index.shaders.length} shaders</div>
          <Wipe at={dimAt} style={stamp}>
            {interactive} follow the pointer
          </Wipe>
        </div>
      )}
    </Window>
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
  const [x, y] = cursorAt(id, useCurrentFrame());
  return (
    <AbsoluteFill>
      {/* The cursor rides inside the punch so it stays on the spot the shader was captured with. */}
      <Punch>
        <Clip name={`pointer-${id}`} />
        <Cursor x={x * 1920} y={y * 1080} />
        <div style={{ ...stamp, position: "absolute", left: x * 1920 + 40, top: y * 1080 + 48, fontSize: 30 }}>
          pointer {x.toFixed(2)} {y.toFixed(2)}
        </div>
      </Punch>
      <LoadCall id={id} />
    </AbsoluteFill>
  );
}

const SNIPPET = ['let sh = serum.load("caustic_pool")?', "let vals = shader.default_values(sh.schema())"];

function Code() {
  const f = useCurrentFrame();
  const runs = len(B.code, B.codeRuns);
  // Line 1 types over the first beat and a half, line 2 over the same span from beat 2.
  const shown = SNIPPET.map((line, i) => line.slice(0, Math.round(line.length * interpolate(f, [beat(2 * i) + 2, beat(2 * i + 1.5)], [0, 1], clamp))));
  const typing = shown.findIndex((s, i) => s.length < SNIPPET[i].length);
  return (
    <AbsoluteFill style={{ background: GROUND }}>
      <Sequence from={runs}>
        <Punch>
          <Clip name="code-caustic_pool" />
        </Punch>
      </Sequence>
      <div style={{ position: "absolute", left: EDGE, bottom: EDGE, display: "flex", flexDirection: "column", alignItems: "flex-start", gap: 20 }}>
        <Wipe at={runs + beat(1)} style={{ ...stamp, fontSize: 44 }}>
          two lines of Blood
        </Wipe>
        <div style={{ ...panel, fontWeight: 400, fontSize: 46, lineHeight: 1.6, color: INK, padding: "26px 40px 26px 32px", width: `${SNIPPET[1].length + 3}ch`, boxSizing: "content-box" }}>
          {shown.map((line, i) => (
            <div key={i}>
              <span style={{ color: RED }}>{i + 1}  </span>
              {line}
              {typing === i && <span style={{ color: RED }}>▌</span>}
            </div>
          ))}
        </div>
      </div>
    </AbsoluteFill>
  );
}

const INK_BLOOM_FRAMES = 90;

function End() {
  const f = useCurrentFrame();
  const total = len(B.end, B.out);
  const url = "blshaders.khimani.dev";
  const typed = url.slice(0, Math.max(0, (f - beat(2)) * 2));
  return (
    <Window
      size={440}
      // The capture is shorter than the end card at slow tempos; slowed so it never runs out.
      footage={<Clip name="open-ink_bloom" rate={Math.min(1, (INK_BLOOM_FRAMES - 2) / total)} />}
      word={(mask) => (
        <>
          serum<span style={{ color: mask ? "#000" : RED }}>.</span>
        </>
      )}
      below={
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", marginTop: 56 }}>
          <div style={{ ...text, fontSize: 64, color: INK, height: 84 }}>{typed}</div>
          <div style={{ display: "flex", gap: 24, alignItems: "center", marginTop: 28, ...text, fontSize: 36, color: INK_2 }}>
            <Wipe at={beat(4)} style={stamp}>
              v0.1.0
            </Wipe>
            <Wipe at={beat(4) + 3}>WGSL shaders for Blood</Wipe>
          </div>
        </div>
      }
    />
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
    {at(B.open, B.reel, <Open />)}
    {at(B.reel, B.count, <Reel />)}
    {at(B.count, B.lens, <Count />)}
    {at(B.lens, B.prism, <PointerShot id="gravity_lens" />)}
    {at(B.prism, B.code, <PointerShot id="prism_beam" />)}
    {at(B.code, B.end, <Code />)}
    {at(B.end, B.out, <End />)}
  </AbsoluteFill>
);
