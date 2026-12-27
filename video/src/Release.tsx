import { Audio, Video } from "@remotion/media";
import type { CSSProperties, ReactNode } from "react";
import { AbsoluteFill, Easing, Img, Sequence, interpolate, random, staticFile, useCurrentFrame } from "remotion";
import index from "../public/loops/index.json";
import { B, CODE_SHADER, END_SHADER, OPEN, POINTERS, REEL_SHOTS, VERSION, beat, cursorAt } from "./timeline";

const GROUND = "#0a0a0a";
const INK = "#f2f2f2";
const INK_2 = "#a2a2a2";
const RED = "#dc1f3a";
const EDGE = 72;
/** Frames a window takes to swell open or pinch shut, and a shot takes to slide. */
const MOVE = 5;

const FONTS = `
@font-face { font-family: mono; src: url("${staticFile("fonts/OpenMono-Regular.woff2")}") format("woff2"); font-weight: 400; }
@font-face { font-family: mono; src: url("${staticFile("fonts/OpenMono-Medium.woff2")}") format("woff2"); font-weight: 500; }
@font-face { font-family: cond; src: url("${staticFile("fonts/OpenMono-CondensedBold.woff2")}") format("woff2"); font-weight: 700; }
`;

const expoOut = Easing.bezier(0.16, 1, 0.3, 1);
const expoIn = Easing.bezier(0.7, 0, 0.84, 0);
const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

const len = (from: number, to: number) => beat(to) - beat(from);
// Frames from a section's first beat to `n` beats into it. beat() rounds per beat, so a bare
// beat(n) inside a section drifts a frame off the global grid the score hits.
const into = (section: number, n: number) => len(section, section + n);
const interactive = index.shaders.filter((s) => s.interactive).length;

const display: CSSProperties = { fontFamily: "cond", fontWeight: 700, lineHeight: 0.8, letterSpacing: "-0.02em", whiteSpace: "nowrap" };
const text: CSSProperties = { fontFamily: "mono", fontWeight: 500, whiteSpace: "pre" };
const stamp: CSSProperties = { ...text, background: RED, color: "#fff", padding: "0 0.4em" };
const corner: CSSProperties = { position: "absolute", left: EDGE, bottom: EDGE };

function Clip({ name, from }: { name: string; from?: number }) {
  return <Video src={staticFile(`clips/${name}.mp4`)} trimBefore={from} muted objectFit="cover" style={{ width: "100%", height: "100%" }} />;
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
 * a stroke width in px: at 0 the letters are at rest, past the frame the footage floods the whole
 * picture. `open` drops the cut-out and shows the footage whole without remounting it.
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

/** Stroke width that floods the frame over the MOVE frames before `end`: a word opening into a full shot. */
function useSwell(end: number, reach: number) {
  return interpolate(useCurrentFrame(), [end - MOVE, end], [0, reach], { ...clamp, easing: expoIn });
}

/** The reverse: a full shot closing down into the next section's word, at rest on frame `end`. */
function usePinch(end: number, reach: number) {
  return interpolate(useCurrentFrame(), [end - MOVE, end], [reach, 0], { ...clamp, easing: expoOut });
}

const CALL = 'serum.load("';
const PREFIX = "let sh = ";
const LINE_2 = "let vals = shader.default_values(sh.schema())";
const caret = <span style={{ color: RED }}>▌</span>;

/**
 * The one text panel. At rest it captions a shot with the call that loads it. With `asCode` rising
 * to 1 the same line is edited into the two-line snippet: the line number and `let sh = ` open in
 * front of the call, `?` closes it, and line 2 opens underneath.
 */
function CodePanel({ id, asCode = 0, line2 = "", editing }: { id: string; asCode?: number; line2?: string; editing?: 1 | 2 }) {
  const opening: CSSProperties = { display: "inline-block", overflow: "hidden", verticalAlign: "top" };
  return (
    <div style={{ ...text, fontWeight: asCode > 0 ? 400 : 500, fontSize: 44, lineHeight: 1.5, background: GROUND, color: asCode > 0 ? INK : INK_2, padding: "14px 30px" }}>
      <div>
        <span style={{ ...opening, width: `${asCode * (3 + PREFIX.length)}ch` }}>
          <span style={{ color: RED }}>1  </span>
          {PREFIX}
        </span>
        {CALL}
        <span style={{ color: INK }}>{id}</span>
        {editing === 1 && caret}")
        {asCode > 0 && "?"}
      </div>
      <div style={{ overflow: "hidden", height: `${asCode * 1.5}em` }}>
        <span style={{ color: RED }}>2  </span>
        {line2}
        {editing === 2 && caret}
      </div>
    </div>
  );
}

const CountCaption = ({ at }: { at: number }) => (
  <Wipe at={at} style={{ ...text, fontSize: 64, color: INK, textAlign: "center", marginTop: 28 }}>
    shaders
  </Wipe>
);

function EndCaptions() {
  const f = useCurrentFrame();
  const url = "blshaders.khimani.dev";
  return (
    <div style={{ display: "flex", flexDirection: "column", alignItems: "center", marginTop: 56 }}>
      <div style={{ ...text, fontSize: 64, color: INK, height: 84 }}>{url.slice(0, Math.max(0, (f - into(B.end, 2)) * 2))}</div>
      <div style={{ display: "flex", gap: 24, alignItems: "center", marginTop: 28, ...text, fontSize: 36, color: INK_2 }}>
        <Wipe at={into(B.end, 4)} style={stamp}>
          {VERSION}
        </Wipe>
        <Wipe at={into(B.end, 4) + 3}>WGSL shaders for Blood</Wipe>
      </div>
      <Wipe at={into(B.end, 5)} style={{ ...text, fontSize: 36, color: INK_2, marginTop: 44 }}>
        Add your own: <span style={{ color: INK }}>github.com/NovusEdge/serum</span>
      </Wipe>
    </div>
  );
}

const wordmark = (mask: boolean) => (
  <>
    serum<span style={{ color: mask ? "#000" : RED }}>.</span>
  </>
);

// A section's window is drawn by the section before it for the pinch, so both must lay it out alike.
const COUNT_SIZE = 860;
const MARK_SIZE = 440;
// Opacity, not visibility: a Wipe inside sets its own visibility and would show through.
const unseen = (node: ReactNode) => <div style={{ opacity: 0 }}>{node}</div>;

function Open() {
  const total = len(B.open, B.reel);
  const swell = useSwell(total, 2000);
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
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", marginTop: 24, opacity: swell > 0 ? 0 : 1 }}>
          <Wipe at={beat(B.forBlood)} style={{ ...text, fontSize: 128, lineHeight: 1.1, color: INK }}>
            for Blood
          </Wipe>
          <Wipe at={beat(B.forBlood + 1)} style={{ ...stamp, fontSize: 48 }}>
            serum {VERSION}
          </Wipe>
        </div>
      }
    />
  );
}

function Reel() {
  const f = useCurrentFrame();
  const total = len(B.reel, B.count);
  const shot = REEL_SHOTS.findLastIndex((_, i) => f >= into(B.reel, i));
  const closing = f >= total - MOVE;
  return (
    <Window
      size={COUNT_SIZE}
      open={!closing}
      swell={usePinch(total, 1500)}
      word={() => "00"}
      below={unseen(<CountCaption at={0} />)}
      footage={REEL_SHOTS.map((id, i) => (
        <Sequence key={id} from={into(B.reel, i)} durationInFrames={len(B.reel + i, B.reel + i + 1)}>
          {/* Shot 0 is the clip the opening word swelled open onto, carried on without a cut. */}
          {i === 0 ? (
            <Clip name={`reel-${id}`} from={len(B.reel - 1, B.reel)} />
          ) : (
            <Punch>
              <Clip name={`reel-${id}`} />
            </Punch>
          )}
        </Sequence>
      ))}
    >
      {!closing && (
        <Wipe style={corner}>
          <CodePanel id={REEL_SHOTS[shot]} />
        </Wipe>
      )}
    </Window>
  );
}

const COLS = 10;
const CELL_W = 192;
const CELL_H = 108;
const ROWS = Math.ceil(index.shaders.length / COLS);
const GRID_TOP = (1080 - ROWS * CELL_H) / 2;
const cellAt = (i: number) => ({ left: (i % COLS) * CELL_W, top: GRID_TOP + Math.floor(i / COLS) * CELL_H });

const LENS_CELL = cellAt(index.shaders.findIndex((s) => s.id === POINTERS[0]));
const CELL_FILLS_FRAME = 1920 / CELL_W;
// The point that stays put while the grid scales until that cell covers the frame.
const LENS_ORIGIN = `${LENS_CELL.left / (1 - 1 / CELL_FILLS_FRAME)}px ${LENS_CELL.top / (1 - 1 / CELL_FILLS_FRAME)}px`;

function Grid({ fill, dimAt, zoom }: { fill: number; dimAt: number; zoom: number }) {
  const f = useCurrentFrame();
  const dim = interpolate(f, [dimAt, dimAt + 4], [1, 0.16], clamp);
  return (
    <AbsoluteFill style={{ transformOrigin: LENS_ORIGIN, transform: `scale(${zoom})` }}>
      {index.shaders.map((s, i) => {
        // Each cell switches on at its own seeded frame, so the grid fills in step with the count.
        const on = Math.floor(random(`cell-${s.id}`) * fill);
        if (f < on) return null;
        const style: CSSProperties = { position: "absolute", ...cellAt(i), width: CELL_W, height: CELL_H, objectFit: "cover", opacity: s.interactive ? 1 : dim };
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
  const total = len(B.count, B.lens);
  const lands = len(B.count, B.countLands);
  const lifts = len(B.count, B.grid);
  const dimAt = len(B.count, B.interactive);
  const n = Math.round(index.shaders.length * interpolate(f, [0, lands], [0, 1], { ...clamp, easing: Easing.bezier(0.33, 0, 0.2, 1) }));
  const swell = useSwell(lifts, 3000);
  // Ends a frame early so the cell has filled the frame on the last frame before the cut to the real shot.
  const zoom = interpolate(f, [total - 1 - MOVE, total - 1], [1, CELL_FILLS_FRAME], { ...clamp, easing: expoIn });
  // The caption takes the unfilled end of the last grid row when that leaves room, else the band under the grid.
  const spare = COLS * ROWS - index.shaders.length;
  const caption: CSSProperties =
    spare >= 5
      ? { left: (COLS - spare) * CELL_W + 40, top: GRID_TOP + (ROWS - 1) * CELL_H, height: CELL_H }
      : { left: EDGE, bottom: 0, height: GRID_TOP };
  return (
    <Window
      size={COUNT_SIZE}
      swell={swell}
      open={f >= lifts}
      word={() => String(n).padStart(2, "0")}
      footage={
        <>
          {/* Cells not yet on leave the digits a readable grey while the count runs. */}
          {f < lifts && <div style={{ position: "absolute", top: GRID_TOP, width: "100%", height: ROWS * CELL_H, background: "#2a2a2a" }} />}
          <Grid fill={lands} dimAt={dimAt} zoom={zoom} />
        </>
      }
      below={<div style={{ opacity: swell > 0 ? 0 : 1 }}>{<CountCaption at={lands} />}</div>}
    >
      {f >= lifts && zoom === 1 && (
        <div style={{ position: "absolute", ...caption, display: "flex", alignItems: "center", gap: 32, ...text, fontSize: 48, color: INK }}>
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

/** A pointer capture with its cursor and coordinate stamp, starting `from` frames into the capture. */
function PointerFootage({ id, from = 0 }: { id: string; from?: number }) {
  const [x, y] = cursorAt(id, useCurrentFrame() + from);
  return (
    <AbsoluteFill>
      <Clip name={`pointer-${id}`} from={from} />
      <Cursor x={x * 1920} y={y * 1080} />
      <div style={{ ...stamp, position: "absolute", left: x * 1920 + 40, top: y * 1080 + 48, fontSize: 30 }}>
        pointer {x.toFixed(2)} {y.toFixed(2)}
      </div>
    </AbsoluteFill>
  );
}

/** Shots change by a push to the left: `enter` slides in from the right from frame 0, `leaveAt` slides out. */
function Slide({ enter = false, leaveAt, children }: { enter?: boolean; leaveAt?: number; children: ReactNode }) {
  const f = useCurrentFrame();
  const entered = enter ? interpolate(f, [0, MOVE], [100, 0], { ...clamp, easing: expoOut }) : 0;
  const left = leaveAt === undefined ? 0 : interpolate(f, [leaveAt, leaveAt + MOVE], [0, -100], { ...clamp, easing: expoOut });
  return <AbsoluteFill style={{ transform: `translateX(${entered + left}%)` }}>{children}</AbsoluteFill>;
}

function Pointers() {
  const f = useCurrentFrame();
  const swap = len(B.lens, B.prism);
  return (
    <AbsoluteFill>
      <Sequence durationInFrames={swap + MOVE}>
        <Slide leaveAt={swap}>
          {/* No punch: the zoom into this shader's grid cell is the move, and the cut should match it at 100%. */}
          <PointerFootage id={POINTERS[0]} />
        </Slide>
      </Sequence>
      <Sequence from={swap}>
        <Slide enter>
          <PointerFootage id={POINTERS[1]} />
        </Slide>
      </Sequence>
      <div style={corner}>
        <CodePanel id={POINTERS[f < swap ? 0 : 1]} />
      </div>
    </AbsoluteFill>
  );
}

const SWAP_FROM: string = POINTERS[1];
const SWAP_TO: string = CODE_SHADER;
// Where the two-line panel sits, as clip-path insets: the loaded shader spreads out from behind it.
const PANEL_INSET = [1080 - EDGE - 160, 1920 - EDGE - 1360, EDGE, EDGE];

/** Runs MOVE frames past its section, pushed out left over the question card underneath. */
function Code() {
  const f = useCurrentFrame();
  const total = len(B.code, B.ask);
  const runs = len(B.code, B.codeRuns);

  // The caption left by the last shot is edited in place: its id is deleted and retyped within the
  // first beat, the rest of line 1 opens around it on beat 1, and line 2 types from beat 1.5 to 3.5.
  const t = (n: number) => into(B.code, n);
  const retype = t(0.4);
  const erased = Math.round(SWAP_FROM.length * interpolate(f, [1, retype], [0, 1], clamp));
  const typed = Math.round(SWAP_TO.length * interpolate(f, [retype, t(1) - 2], [0, 1], clamp));
  const id = f < retype ? SWAP_FROM.slice(0, SWAP_FROM.length - erased) : SWAP_TO.slice(0, typed);
  const asCode = interpolate(f, [t(1), t(1) + 4], [0, 1], { ...clamp, easing: expoOut });
  const line2 = LINE_2.slice(0, Math.round(LINE_2.length * interpolate(f, [t(1.5), t(3.5)], [0, 1], clamp)));
  const editing = f < t(1) ? 1 : line2.length < LINE_2.length && f >= t(1.5) ? 2 : undefined;

  const spread = interpolate(f, [runs, runs + MOVE + 1], [1, 0], { ...clamp, easing: expoOut });
  return (
    <Slide leaveAt={total}>
      <AbsoluteFill style={{ background: GROUND }}>
        <Sequence from={runs}>
          <AbsoluteFill style={{ clipPath: `inset(${PANEL_INSET.map((px) => `${px * spread}px`).join(" ")})` }}>
            <Clip name={`code-${CODE_SHADER}`} />
          </AbsoluteFill>
        </Sequence>
        <Sequence durationInFrames={MOVE}>
          <Slide leaveAt={0}>
            <PointerFootage id={SWAP_FROM} from={len(B.prism, B.code)} />
          </Slide>
        </Sequence>
        <div style={{ ...corner, display: "flex", flexDirection: "column", alignItems: "flex-start", gap: 20 }}>
          <Wipe at={t(5)} style={{ ...stamp, fontSize: 44 }}>
            two lines of Blood
          </Wipe>
          <CodePanel id={id} asCode={asCode} line2={line2} editing={editing} />
        </div>
      </AbsoluteFill>
    </Slide>
  );
}

const BLOOD_SIZE = 380;
// Open Mono Condensed Bold sits its baseline 0.06em above the bottom of a 0.8em line box and has a
// 0.69em cap height; the drop mark stands on that baseline at cap height.
const BASELINE = 0.74;
const CAP = 0.69;
const BLOOD_DARK = "#a3122a";

// One per stem or bowl of "Blood": x and width in em from the word's left edge, final length in em,
// and how many frames after the word has filled it starts to run.
const DRIPS = [
  { x: 0.075, w: 0.05, length: 0.5, delay: 4 },
  { x: 0.33, w: 0.036, length: 0.2, delay: 14 },
  { x: 0.69, w: 0.056, length: 0.72, delay: 0 },
  { x: 1.08, w: 0.036, length: 0.26, delay: 9 },
  { x: 1.69, w: 0.046, length: 0.42, delay: 6 },
  { x: 2.335, w: 0.05, length: 0.64, delay: 2 },
];
const DRIP_RUN = 34;
const easeOut = Easing.out(Easing.cubic);

/** "Blood" filling from the baseline up, then running: the one place red is a fill. `f` counts from the beat it lands on. */
function BloodWord({ f }: { f: number }) {
  const rise = interpolate(f, [0, 6], [0, 1], { ...clamp, easing: easeOut });
  return (
    <div style={{ position: "relative", fontSize: BLOOD_SIZE, filter: "url(#wet)" }}>
      <div
        style={{
          ...display,
          fontSize: "1em",
          backgroundImage: `linear-gradient(176deg, #e8324e 10%, ${RED} 40%, ${BLOOD_DARK} 86%)`,
          backgroundClip: "text",
          WebkitBackgroundClip: "text",
          color: "transparent",
          clipPath: `inset(${100 - 100 * rise}% 0 0 0)`,
        }}
      >
        Blood
      </div>
      {DRIPS.map((d, i) => {
        const run = easeOut(interpolate(f, [6 + d.delay, 6 + d.delay + DRIP_RUN], [0, 1], clamp));
        if (run === 0) return null;
        const bead = d.w * 1.5;
        return (
          <div key={i} style={{ position: "absolute", left: `${d.x}em`, top: `${BASELINE - 0.04}em`, width: `${d.w}em`, height: `${0.04 + d.length * run}em`, background: BLOOD_DARK, borderRadius: `0 0 ${d.w}em ${d.w}em` }}>
            <div style={{ position: "absolute", left: `${(d.w - bead) / 2}em`, bottom: 0, width: `${bead}em`, height: `${bead * 1.2}em`, borderRadius: "50%", background: BLOOD_DARK }} />
          </div>
        );
      })}
    </div>
  );
}

/** Blood's drop mark, used as published: it only falls in, lands with a small squash and throws a splash. */
function DropMark({ f }: { f: number }) {
  const fall = interpolate(f, [-MOVE, 0], [-1000, 0], { ...clamp, easing: expoIn });
  const squash = interpolate(f, [0, 2, 7], [1, 0.86, 1], clamp);
  const height = CAP * BLOOD_SIZE;
  return (
    <div style={{ position: "relative", height, marginBottom: (0.8 - BASELINE) * BLOOD_SIZE, marginRight: 0.1 * BLOOD_SIZE, visibility: f < -MOVE ? "hidden" : "visible" }}>
      <div style={{ position: "relative", transformOrigin: "50% 100%", transform: `translateY(${fall}px) scale(${1 / Math.sqrt(squash)}, ${squash})` }}>
        <Img src={staticFile("blood-drop.svg")} style={{ height, display: "block" }} />
        {/* A wet highlight laid over the mark and masked to its shape; the mark underneath is the published file. */}
        <div
          style={{
            position: "absolute",
            inset: 0,
            maskImage: `url(${staticFile("blood-drop.svg")})`,
            maskSize: "100% 100%",
            background: "radial-gradient(ellipse 13% 22% at 33% 60%, rgba(255,255,255,0.55), rgba(255,255,255,0) 100%), linear-gradient(176deg, rgba(255,255,255,0.1) 20%, rgba(0,0,0,0) 50%, rgba(60,0,10,0.3) 95%)",
          }}
        />
      </div>
      {f >= 0 &&
        Array.from({ length: 9 }, (_, i) => {
          const angle = Math.PI * (1.12 + 0.76 * random(`splash-angle-${i}`));
          const speed = 16 + 20 * random(`splash-speed-${i}`);
          const size = (10 + 16 * random(`splash-size-${i}`)) * interpolate(f, [4, 16], [1, 0], clamp);
          return (
            <div
              key={i}
              style={{
                position: "absolute",
                left: "50%",
                bottom: 0,
                width: size,
                height: size,
                borderRadius: "50%",
                background: RED,
                transform: `translate(${Math.cos(angle) * speed * f - size / 2}px, ${Math.sin(angle) * speed * f + 1.6 * f * f}px)`,
              }}
            />
          );
        })}
    </div>
  );
}

function Ask() {
  const f = useCurrentFrame();
  const total = len(B.ask, B.end);
  const sinceLanding = f - len(B.ask, B.blood);
  // Drains out the bottom, the way the drips run, so the wordmark can land on the beat behind it.
  const drain = interpolate(f, [total - MOVE, total], [0, 100], { ...clamp, easing: expoIn });
  return (
    <AbsoluteFill style={{ background: GROUND, alignItems: "center", justifyContent: "center", transform: `translateY(${drain}%)` }}>
      <svg width={0} height={0}>
        {/* Blur then alpha threshold: drips and letters join with a wet fillet instead of a hard corner. The region is tall because the drips run far below the word's own box. */}
        <filter id="wet" x="-5%" y="-5%" width="110%" height="340%">
          <feGaussianBlur in="SourceGraphic" stdDeviation={5} result="blur" />
          <feColorMatrix in="blur" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 20 -8" result="goo" />
          <feComposite in="SourceGraphic" in2="goo" operator="atop" />
        </filter>
      </svg>
      <div style={{ marginTop: -300 }}>
        <Wipe at={2} style={{ ...text, fontSize: 84, color: INK, marginBottom: 44 }}>
          Want some shaders in
        </Wipe>
        <div style={{ display: "flex", alignItems: "flex-end" }}>
          <DropMark f={sinceLanding} />
          {/* Laid out from the first frame so the line above does not shift when the word lands. */}
          <div style={{ display: "flex", visibility: sinceLanding < 0 ? "hidden" : "visible" }}>
            <BloodWord f={sinceLanding} />
            <div style={{ ...display, fontSize: BLOOD_SIZE, color: INK }}>?</div>
          </div>
        </div>
      </div>
    </AbsoluteFill>
  );
}

function End() {
  return <Window size={MARK_SIZE} footage={<Clip name={`end-${END_SHADER}`} />} word={wordmark} below={<EndCaptions />} />;
}

const at = (from: number, to: number, node: ReactNode) => (
  <Sequence from={beat(from)} durationInFrames={len(from, to)}>
    {node}
  </Sequence>
);

export const Release = () => (
  <AbsoluteFill style={{ background: GROUND }}>
    <style>{FONTS}</style>
    {/* One frame late: on the decoded file a hit otherwise peaks 15-23 ms before its picture event. */}
    <Sequence from={1}>
      <Audio src={staticFile("score.wav")} />
    </Sequence>
    {at(B.open, B.reel, <Open />)}
    {at(B.reel, B.count, <Reel />)}
    {at(B.count, B.lens, <Count />)}
    {at(B.lens, B.code, <Pointers />)}
    {at(B.end, B.out, <End />)}
    {/* The code shot is pushed off the question card under it, so it overruns into that section and sits on top. */}
    <Sequence from={beat(B.ask)} durationInFrames={len(B.ask, B.end)}>
      <Ask />
    </Sequence>
    <Sequence from={beat(B.code)} durationInFrames={len(B.code, B.ask) + MOVE}>
      <Code />
    </Sequence>
  </AbsoluteFill>
);
