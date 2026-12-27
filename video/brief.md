# serum v0.1.0 release video

GOAL:    a viewer sees that serum is 70 original, live WGSL shaders for Blood, each loaded in two lines, and goes to blshaders.khimani.dev.

OUTPUT:  Remotion 4.0.x (pinned in package.json), 1920x1080, H.264 MP4 yuv420p + AAC, `out/serum-v0.1.0.mp4`.

TIME:    42 s x 30 fps = 1260 frames. No loop. 120 BPM: 15 f per beat, 60 f per bar.

LOOK:    the gallery's own world. Ground #0a0a0a, ink #f2f2f2, secondary ink #a3a3a3, rule #262626, ONE accent red #dc1f3a.
         Type: Open Mono (self-hosted, `site/src/fonts`). Labels Condensed Medium 28 px, uppercase, tracking .08em.
         Titles Condensed Bold 96 px. Wordmark `serum` Condensed Bold 220 px, lowercase. Code Regular 34 px.
         Shader footage is the only colour besides the accent. Text sits on ground, never on footage.

MOTION:  text reveals ease-out-expo (0.16, 1, 0.3, 1) over 18 f; text exits ease-in-expo over 8 f.
         The wall pull-back: ease-in-out-quart (0.76, 0, 0.24, 1) over 60 f.
         Cursor: Catmull-Rom path, no easing on top (the path speed is the motion).
         Typing: 1 character per frame.

SHOTS:   (frames)
  1  0-90      ink_bloom full frame. Wordmark lower-left on an 80 px ground strip, in at f24. Hard cut out on beat 6.
  2  90-450    reel: 12 showpieces, 30 f each, hard cuts on every second beat. Strip at the bottom (80 px ground)
               carries the shader name and category, which change with the cut and do not animate.
               Order: caustic_pool, desert_dunes, neon_tubes, jellyfish_drift, bauhaus_grid, ringed_planet,
               curl_streams, low_poly_sea, julia_morph, paper_cutout, column_hall, vhs_tape.
  3  450-660   the wall: all 70 CI loops in a 10x7 grid of 192x108 cells over the top 756 px. Opens on vhs_tape's
               cell scaled to fill the frame and pulls back to the full grid over f450-510 (hero move).
               Title "70 shaders. All original." in the bottom band, in at f510, holds to f660.
  4  660-870   pointer: gravity_lens f660-765, prism_beam f765-870, full frame, with a drawn cursor on a scripted
               path (the same path drives frame.pointer in the capture). Strip: "12 follow the pointer".
  5  870-1080  code: left half ground with the snippet typing in from f885; right half caustic_pool cropped to 960 px.
               Title "Two lines of Blood." above the code from f870.
  6  1080-1260 end card on ground: wordmark centred-left on a 12-column grid, "WGSL shaders for Blood · v0.1.0"
               below in secondary ink, "blshaders.khimani.dev" in red. Everything in by f1110, holds 5 s.

BANNED:  purple/blue gradients, glow and bloom added in compositing, lens flares, particles, sparkles, turntable spins,
         fade-and-slide-up on every element, all elements entering at once, text that moves while read,
         text over footage, crossfades between reel shaders (hard cuts only), Ken Burns zooms on footage.
         The shaders' own neon and light are content, not compositing, and stay.

SOUND:   numpy synthesis: a low pad bed in A minor at 120 BPM, a short filtered click on each reel cut (1 f after),
         a low thump on the wall pull-back landing (f510) and on the end card (f1080). Two-pass loudnorm to
         -14 LUFS integrated, -1 dBTP.

QA:      stills at f0, 24, 89, 90, 120, 449, 450, 480, 510, 659, 660, 765, 870, 885, 1000, 1080, 1110, 1259.
         Text contrast >= 4.5:1. At most 3 flashes per second (reel cuts are 1 per second).
         Shot boundary diffs contain only the planned change. Hits verified on the decoded MP4.
