# serum v0.2.0 release video

GOAL:    in under 30 s a viewer sees that serum is 83 WGSL shaders for Blood, that 15 follow the pointer, that one
         loads in two lines, and goes to blshaders.khimani.dev.

OUTPUT:  Remotion 4.0.551, 1920x1080, H.264 yuv420p + AAC 320k, `out/serum-v0.2.0.mp4`.

TIME:    55 beats. Every frame number comes from `BPM` and `beat(n)` in `src/timeline.ts`; at 130 BPM that is
         762 frames (25.4 s). Clip lengths set the tempo floor: 120 BPM (the stained_glass reel clip runs two
         beats), where it is 27.5 s.

CAST:    which shader plays where is a set of plain lists in `src/timeline.ts` (REEL, OPEN, POINTERS, CODE_SHADER,
         END_SHADER, plus the version string). Swapping one changes the picture and the capture list, not the
         layout. Each list says what its slot asks of a shader.

IDEA:    the shaders are the ink. Display type is never coloured: each display word is a window cut out of the
         ground, and shader footage plays inside the letters. Everything else on screen is the gallery's own
         interface type, small, on the left edge.

TYPE:    two roles, no others.
  window   Open Mono Condensed Bold, tracking -0.02em, 440-860 px, centred. SHADERS, the count, and the `serum.`
           wordmark (lowercase with its red full stop, as on the site). Filled with footage, never with a colour.
  text     Open Mono Medium (Regular for code), sentence case or code as written, 30-128 px. Ink #f2f2f2 on the
           ground #0a0a0a. Over footage it sits on a plain ground-coloured panel, no border.
  red      #dc1f3a only as a stamp background under white text, line numbers and the caret.
  No glow, no blur, no uppercase outside the window words, no red type, with one exception:
  Blood    on the question card the word "Blood" is set in Open Mono Condensed Bold and filled red, and it runs.
           Beside it stands Blood's drop mark, as published (`public/blood-drop.svg`): not redrawn, not
           recoloured, shown on this card only, to say "for Blood". serum's own wordmark never carries it.

MOTION:  windows land from 105% over 5 f (ease-out-expo). Captions and stamps print left to right over 4 f. Code
         types. Footage settles from 106% over its first beat. Nothing fades.

MOVES:   every section boundary is one of four 5-frame moves, each finishing on the beat.
  swell    a word opens: its stroke grows until the footage inside floods the frame. The shot it opens onto is
           the footage that was in the letters, so there is no cut.
  pinch    the reverse: a full shot closes down into the next section's word, then the fill changes on the beat.
  zoom     the grid scales about one cell until that cell fills the frame, then cuts to the same shader at 1080p.
  push     a shot slides out left as the next slides in from the right, starting on the beat.
  The text panel never leaves between the pointer shots and the code: it is edited in place.

SHOTS:   (beats)
  0-5    SHADERS as a window; the shader inside changes every beat (caustic_pool, mesh_gradient, halftone_cmyk,
         curl_streams, stained_glass). Beat 2 "for Blood" prints under it; beat 3 the `serum v0.2.0` stamp.
  5      SWELL: the word opens onto stained_glass, which plays on as the first reel shot.
  5-17   reel: 12 shaders full frame, one per beat. One panel stays bottom-left and shows the call that loads the
         shader on screen, `serum.load("neon_tubes")`; only the id changes on the cut.
  17     PINCH: the last reel shot (vhs_tape) closes down into the digits 00.
  17-21  the count 00 -> 83 as a window onto the 83-cell grid, cells switching on with the count. Lands on 83 at
         beat 19 with "shaders" under it.
  21     SWELL: the digits open onto the grid they were showing.
  21-25  the whole grid playing, "83 shaders" in the unfilled end of its last row. Beat 23: the 68 others dim,
         the 15 pointer shaders stay lit, and the stamp "15 follow the pointer" prints.
  25     ZOOM: the grid scales about the liquid_chrome cell until it fills the frame; cut to the 1080p capture.
  25-29  liquid_chrome dented by a drawn cursor; a stamp rides the cursor with its live coordinates.
  29     PUSH: liquid_chrome out left, gravity_lens in from the right; the panel stays and its id changes.
  29-33  gravity_lens, the same.
  33     PUSH: gravity_lens out left onto empty ground; the panel stays.
  33-37  the caption is edited into the snippet: `gravity_lens` is deleted and `caustic_pool` typed (beat 33-34),
         `1  let sh = ` opens in front of the call and `?` closes it (beat 34), line 2 types (beat 34.5-36.5).
  37     the shader the two lines load spreads out from behind the panel to fill the frame.
  37-41  caustic_pool behind the panel. Beat 38: the stamp "two lines of Blood".
  41     PUSH: the code shot out left onto empty ground.
  41-43  "Want some shaders in" prints, with the line below it left empty.
  43     the drop mark falls in and lands on the beat with a small squash and a splash; "Blood" fills from the
         baseline up over 6 f, followed by an ink "?".
  43-47  drips run from the stems and bowls of the word, each at its own pace, slowing as they lengthen; all
         have settled a beat before the card leaves.
  47     the card drains out the bottom over the 5 f before the beat; `serum.` lands on the beat.
  47-55  `serum.` as a window onto ink_bloom. Beat 49 the URL types; beat 51 `v0.2.0` and "WGSL shaders for Blood";
         beat 52 "Add your own: github.com/NovusEdge/serum" prints under them, the last thing to arrive.

SOUND:   the score plays one frame late, so a hit lands on its picture event in the decoded file.

FACTS:   83 and 15 are counted from `public/loops/index.json` at render time, not typed in.

BANNED:  Blood's mascot and serif face, and its drop mark anywhere but the question card; glow; tinting shader
         footage; a full-screen word with no shader in it (the question card excepted); loose text over footage without a panel; crossfades; cuts faster than one per beat (WCAG 2.3.1 allows
         at most 3 flashes per second); the word "original".

QA:      stills on each section's landing beat and on each swell; hits within one frame on the decoded MP4.
