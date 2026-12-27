// The score, in Strudel. Runs in the page that score/render.mjs opens, after initStrudel() has put
// Strudel's functions on globalThis. One Strudel cycle is one 4/4 bar; `on` builds per-beat masks
// from the picture's section starts so every layer enters and leaves on the cut.
//
// Built-in synths and noise only: Dirt-Samples and tidal-drum-machines state no licence, and this
// track ships in a public release video.

/** Mini-notation over the whole piece, one bar per cycle: `mark` for beats where `test(b)`, `~` elsewhere. */
function perBeat(totalBeats, test, mark) {
  const bars = [];
  for (let bar = 0; bar < totalBeats / 4; bar++) {
    const steps = [0, 1, 2, 3].map((i) => (test(bar * 4 + i) ? mark : "~"));
    bars.push(`[${steps.join(" ")}]`);
  }
  return `<${bars.join(" ")}>`;
}

export function track(cue) {
  const { B, words } = cue;
  const total = B.out;
  const within = (from, to) => (b) => b >= from && b < to;
  const mask = (test) => perBeat(total, test, "1");
  const hitsAt = (list) => perBeat(total, (b) => list.includes(b), "x");

  // The drums drop out under the "Want some shaders in" line and come back with the drop's splash.
  const groove = (b) => within(B.reel, B.count)(b) || within(B.countLands, B.ask)(b) || within(B.blood, B.end)(b);
  const full = (b) => groove(b) && !within(B.code, B.codeRuns)(b);
  const lift = (b) => within(B.grid, B.code)(b) || within(B.codeRuns, B.end)(b);

  const kick = s("sbd*4").decay(0.42).penv(30).pdecay(0.045).gain(1.15).mask(mask(groove));

  const clap = stack(
    s("white").bpf(1700).bpq(1.4).decay(0.14),
    s("pink").bpf(900).bpq(2).decay(0.06),
  )
    .struct("~ x ~ x")
    .sustain(0)
    .room(0.35)
    .gain(0.75)
    .mask(mask(full));

  const hats = s("white*16")
    .hpf(9500)
    .decay("0.03 0.02 0.045 0.02")
    .sustain(0)
    .gain("0.32 0.18 0.26 0.18")
    .pan(sine.range(0.4, 0.6).fast(2))
    .mask(mask(groove));

  const openHat = s("[~ white]*4").hpf(7200).decay(0.16).sustain(0).gain(0.3).mask(mask(full));

  // A rolling A-minor 16th line; the filter opens over each 4-bar phrase and the first 16th of each
  // beat is dropped so the kick owns the low end.
  const bass = note("<[~ a1 a1 a2 ~ a1 c2 a1 ~ a1 a1 e2 ~ a1 g1 a1] [~ a1 a1 a2 ~ a1 c2 a1 ~ f1 f1 f2 ~ g1 g1 g2]>")
    .s("sawtooth")
    .lpf(sine.range(380, 2400).slow(4))
    .lpq(9)
    .decay(0.11)
    .sustain(0)
    .shape(0.35)
    .gain(0.62)
    .mask(mask(groove));

  const stab = note("<[a3,c4,e4,g4] [f3,a3,c4,e4]>")
    .s("supersaw")
    .struct("~ ~ x ~ ~ ~ ~ ~ ~ ~ x ~ ~ x ~ ~")
    .detune(0.4)
    .lpf(2600)
    .decay(0.18)
    .sustain(0)
    .room(0.6)
    .delay(0.35)
    .delaytime(0.3515625)
    .delayfeedback(0.35)
    .gain(0.42)
    .mask(mask(lift));

  // Before the reel: a filtered drone that swells under the opening words.
  const intro = note("a1")
    .s("supersaw")
    .lpf(sine.range(200, 900).slow(2))
    .attack(1.2)
    .release(0.4)
    .room(0.7)
    .gain(0.45)
    .mask(mask(within(B.open, B.reel)));

  // The count builds over two beats with the drums out, then lands.
  const riser = s("white")
    .struct(hitsAt([B.count, B.ask]))
    .attack(0.9)
    .release(0.05)
    .hpf(1200)
    .lpf(9000)
    .gain(0.55)
    .room(0.4)
    .clip(2);

  const impact = stack(
    s("sbd").decay(1.4).penv(48).pdecay(0.18).gain(1.5),
    s("white").lpf(2400).decay(0.5).sustain(0).room(0.9).gain(0.7),
  ).struct(hitsAt(cue.thumps));

  const wordHit = stack(
    s("sine").note("a2").penv(14).pdecay(0.07).decay(0.18).sustain(0).gain(0.9),
    s("white").bpf(2200).bpq(1.2).decay(0.05).sustain(0).gain(0.55),
  ).struct(hitsAt(words));

  // After the wordmark: the stab chord held and left to ring out.
  const tail = note("[a2,e3,a3,c4,e4]")
    .s("supersaw")
    .struct(hitsAt([B.end]))
    .detune(0.5)
    .lpf(1800)
    .attack(0.02)
    .release(3.5)
    .clip(6)
    .room(0.95)
    .gain(0.5);

  // velocity scales every layer's gain; .gain() here would replace them. Keeps the 16-bit export
  // below full scale so master.sh normalises a clean signal.
  return stack(kick, clap, hats, openHat, bass, stab, intro, riser, impact, wordHit, tail).velocity(0.7);
}
