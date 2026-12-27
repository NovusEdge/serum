# serum v0.1.0 release video

GOAL:    in under 30 s a viewer sees that serum is 70 live WGSL shaders for Blood, each loaded in two lines, and goes to blshaders.khimani.dev.

OUTPUT:  Remotion 4.0.551, 1920x1080, H.264 yuv420p + AAC 320k, `out/serum-v0.1.0.mp4`.

TIME:    56 beats at 128 BPM, 30 fps: 788 frames (26.3 s). Frame of beat n is round(n x 14.0625).

LOOK:    the pacing and phosphor treatment of Blood's launch video (kinetic type, red glow on black, a type event
         on nearly every beat), in serum's own type: Open Mono Condensed Bold, uppercase, 230-300 px.
         Not Blood's serif or logo: serum is a library for Blood, not a Blood product.
         Type red #ff2d43 with a three-layer glow; ground #0a0a0a under a dark red radial backdrop.
         Shader footage stays in full colour and is the only other colour.

MOTION:  words land over 5 f from 125% scale and 10 px blur (ease-out-expo), then drift 3% while held.
         Exits stretch 1.6x wide and blur over 4 f (ease-in-expo). Footage punches in from 106% over its beat.
         Name stamps land over 3 f from 130%. Code types 3 characters per frame.

SHOTS:   (beats)
  0-6    a red rule draws across, then SHADERS / FOR / BLOOD land one per beat and stretch out.
  6-22   reel: 16 showpieces, one per beat, each with a red name stamp.
  22-30  count: 00 -> 70 over 4 beats while the 70-cell grid switches on cell by cell; SHADERS lands with 70;
         at beat 28 the dimming lifts and the full grid plays.
  30     LIVE.
  31-35  gravity_lens following a drawn cursor.
  35-37  FOLLOWS / YOUR CURSOR.
  37-41  prism_beam following the cursor.
  41-46  the two-line snippet types in beside caustic_pool.
  46-50  TWO LINES / OF BLOOD.
  50-56  serum wordmark, the URL typing in, "v0.1.0 · WGSL shaders for Blood".

BANNED:  Blood's logo, mascot and serif face; tinting shader footage; text over footage other than name stamps;
         crossfades; cuts faster than one per beat (WCAG 2.3.1 allows at most 3 flashes per second).

SOUND:   numpy synthesis at 128 BPM: A minor pad ducked by a kick on every beat from the reel to the code,
         off-beat hats, a tick on each cut, a noise-and-tom hit on each word, low thumps when 70 lands and on
         the wordmark. Two-pass loudnorm to -14 LUFS, -1 dBTP.

QA:      stills on each section's landing beat; hits within one frame on the decoded MP4.
