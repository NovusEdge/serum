# serum v0.1.0 release video

GOAL:    in under 30 s a viewer sees that serum is 70 WGSL shaders for Blood, that 12 follow the pointer, that one
         loads in two lines, and goes to blshaders.khimani.dev.

OUTPUT:  Remotion 4.0.551, 1920x1080, H.264 yuv420p + AAC 320k, `out/serum-v0.1.0.mp4`.

TIME:    48 beats. Every frame number comes from `BPM` and `beat(n)` in `src/timeline.ts`; at 128 BPM that is
         675 frames (22.5 s). It stays under 30 s down to 96 BPM. Clip lengths set the floor: 69 BPM.

IDEA:    the shaders are the ink. Display type is never coloured: each display word is a window cut out of the
         ground, and shader footage plays inside the letters. Everything else on screen is the gallery's own
         interface type, small, on the left edge.

TYPE:    two roles, no others.
  window   Open Mono Condensed Bold, tracking -0.02em, 440-860 px, centred. SHADERS, the count, and the `serum.`
           wordmark (lowercase with its red full stop, as on the site). Filled with footage, never with a colour.
  text     Open Mono Medium (Regular for code), sentence case or code as written, 30-72 px. Ink #f2f2f2 on the
           ground #0a0a0a. Over footage it sits on a ground-coloured panel with an 8 px red left edge.
  red      #dc1f3a only as a stamp background under white text, the panel edge, line numbers and the caret.
  No glow, no blur, no uppercase outside the window words, no red type.

MOTION:  windows land from 105% over 5 f (ease-out-expo) and leave by swelling: the letter stroke grows over 5 f
         until the footage floods the frame, and the next shot cuts in on the beat. Captions and stamps print left
         to right over 4 f. Code types. Footage settles from 106% over its first beat. Nothing fades.

SHOTS:   (beats)
  0-4    SHADERS as a window; the shader inside changes every beat (caustic_pool, desert_dunes, curl_streams,
         stained_glass). Beat 2 "for Blood" prints under it; beat 3 the `serum v0.1.0` stamp. Swells into the reel.
  4-16   reel: 12 shaders full frame, one per beat. One panel stays bottom-left and shows the call that loads the
         shader on screen, `serum.load("neon_tubes")`; only the id changes on the cut.
  16-20  the count 00 -> 70 as a window onto the 70-cell grid, cells switching on with the count. Lands on 70 at
         beat 18 with "shaders" under it. Swells open.
  20-24  the whole grid playing, "70 shaders" in the band under it. Beat 22: the 58 others dim, the 12 pointer
         shaders stay lit, and the stamp "12 follow the pointer" prints.
  24-28  gravity_lens following a drawn cursor; a stamp rides the cursor with its live coordinates.
  28-32  prism_beam, the same.
  32-40  the two lines type into the same panel on an empty ground (line numbers 1 and 2). Beat 36: caustic_pool,
         the shader they load, fills the frame behind the panel. Beat 37: the stamp "two lines of Blood".
  40-48  `serum.` as a window onto ink_bloom. Beat 42 the URL types; beat 44 `v0.1.0` and "WGSL shaders for Blood".

FACTS:   70 and 12 are counted from `public/loops/index.json` at render time, not typed in.

BANNED:  Blood's logo, mascot and serif face; glow; tinting shader footage; a full-screen word with no shader in
         it; loose text over footage without a panel; crossfades; cuts faster than one per beat (WCAG 2.3.1 allows
         at most 3 flashes per second); the word "original".

QA:      stills on each section's landing beat and on each swell; hits within one frame on the decoded MP4.
