# Shader concepts

| id | category | motion | interactive | batch | concept |
|---|---|---|---|---|---|
| dot_grid | pattern | static | no | 1 | A paper-like grid of dots, each nudged slightly off its place, for a settings page or empty state. |
| soft_bands | background | animated | no | 1 | Wide diagonal bands of two colours drifting under fine grain, behind a hero heading or login card. |
| contour_drift | background | animated | no | 1 | Thin topographic contour lines slowly shifting over a dark ground, low contrast, behind a dashboard or analytics landing page. |
| drifting_bokeh | background | animated | no | 2 | Soft out-of-focus discs of light drifting and breathing on a dusky ground, behind a login card or welcome screen. |
| silk_folds | background | animated | no | 2 | Large soft folds of satin lit from one side, slowly settling and shifting, behind a pricing page or product hero. |
| ripple_pool | background | animated | no | 2 | Faint concentric ripples spreading from slow drops on a calm surface, behind a meditation, onboarding or empty inbox screen. |
| blueprint_grid | background | static | no | 2 | A faint engineering grid with minor and major lines, tick marks and a soft vignette, behind a developer tool's landing page. |
| cloud_deck | background | animated | no | 2 | Flat layered bands of soft cloud drifting across a pale sky, for a weather, travel or settings header. |
| linen_weave | texture | static | no | 1 | Woven linen with uneven threads and slubs in one tone, as a tactile surface for cards, sidebars or a print-style page. |
| brushed_metal | texture | static | no | 2 | Fine directional brushed-steel streaks under a broad soft highlight, for a toolbar, media player panel or hardware product page. |
| terrazzo | texture | static | no | 2 | Chips of coloured stone scattered through pale cement, each chip a different size and tone, for empty states and section fills. |
| paper_fiber | texture | static | no | 2 | Warm uncoated paper with faint fibres, specks and gentle tooth, behind a notes, writing or document app. |
| wood_grain | texture | static | no | 2 | Planed wood with flowing growth rings and occasional knots, for a desk-style surface, recipe card or board game table. |
| truchet_arcs | pattern | static | no | 1 | Quarter-circle Truchet tiles in two inks joining into meandering paths, for headers, empty states or a profile banner. |
| herringbone | pattern | static | no | 2 | Herringbone parquet of thin rectangular tiles, each tile a slightly different tone, for a footer, card back or section fill. |
| wave_stripes | pattern | animated | no | 2 | Stacked parallel wavy lines undulating gently in an op-art rhythm, for a section divider or hero strip. |
| hex_pulse | pattern | animated | no | 2 | A honeycomb of hexagon outlines with a slow diagonal pulse of brightness moving through it, for a status or monitoring page. |
| tumbling_blocks | pattern | static | no | 2 | Isometric cubes built from three-toned rhombuses, the classic quilt illusion, for a builder, docs or developer page. |
| orbit_loader | ui | animated | no | 1 | Three dots orbiting a centre with fading trails, a loading spinner placed over its own background colour. |
| skeleton_shimmer | ui | animated | no | 2 | Rounded placeholder bars for a list row with a soft light sweeping across them, shown while content loads. |
| focus_ring | ui | animated | no | 2 | A rounded rectangle outline with a glow travelling around its border, marking a focused input or selected card. |
| progress_wave | ui | animated | no | 2 | A horizontal progress bar filled with a liquid that sloshes at its surface; a control sets the fill level. |
| pulse_badge | ui | animated | no | 2 | A small solid dot emitting expanding rings that fade out, a live or recording indicator beside a label. |
| lantern_relief | showpiece | animated | yes | 1 | A wall of embossed geometric tiles lit by a warm point light; the pointer carries the light, centred it lights the wall evenly. |
| iron_filings | showpiece | animated | yes | 1 | Thousands of short dark strokes aligned along a two-pole magnetic field on cream paper; the pointer moves one pole, centred the field is symmetric. |
| gyroid_cave | showpiece | animated | no | 1 | Gliding through a glowing gyroid lattice in fog, the camera advancing exactly one lattice period per loop, raymarched in few steps. |
| orbiting_spheres | showpiece | animated | no | 1 | Three matte spheres circling on a pale floor under one light, with soft shadows and contact darkening, raymarched. |
| curl_streams | showpiece | animated | no | 1 | Streaky ribbons of colour flowing along a smooth swirling curl field, like dye drawn through slow water. |
| bauhaus_grid | showpiece | animated | no | 1 | A grid of circles, quarter-circles and bars in primary colours on cream, rearranging tile by tile on each beat. |
| gravity_lens | showpiece | animated | yes | 2 | A black hole bending bright concentric rings and a checker floor around it; the pointer moves the hole, centred it sits mid-frame. |
| prism_beam | showpiece | animated | yes | 2 | A white beam strikes a glass prism and fans into a spectrum on a dark wall; the pointer aims the beam's origin. |
| reed_field | showpiece | animated | yes | 2 | Tall reeds swaying in layered rows against dusk; the pointer parts them like a hand, centred a clearing opens mid-frame. |
| shadow_pillars | showpiece | animated | yes | 2 | Seen from above, scattered pillars cast long soft shadows from a lamp; the pointer moves the lamp, centred shadows radiate outward. |
| turing_spots | showpiece | animated | no | 2 | Organic spots and stripes like animal markings slowly merging and splitting, a reaction-diffusion look in two inks. |
| caustic_pool | showpiece | animated | no | 2 | Bright rippling caustic light networks dancing across the tiled floor of a sunlit swimming pool. |
| neon_tubes | showpiece | animated | no | 2 | Geometric neon tube shapes glowing on a dark brick wall, with soft halos and an occasional flicker. |
| moire_rings | showpiece | animated | no | 2 | Two sets of fine concentric rings sliding across each other, producing shifting moiré interference in black and white. |
| glitch_sort | showpiece | animated | no | 2 | A sunset gradient torn into vertical runs of sorted colour that slide and snap like a pixel-sorted glitch. |
| low_poly_sea | showpiece | animated | no | 2 | A flat-shaded triangulated sea rolling under a low sun, each facet catching light as the swell passes. |
| ringed_planet | showpiece | animated | no | 2 | A banded gas giant with a tilted ring system, lit from one side, its bands slowly rotating against black. |
| tesseract | showpiece | animated | no | 2 | A glowing wireframe hypercube rotating through four dimensions, its inner and outer cubes turning inside out. |
| string_harmonics | showpiece | animated | no | 2 | Several glowing strings vibrating in standing-wave harmonics, nodes still and antinodes blurred with light. |
| paper_cutout | showpiece | animated | no | 2 | Layered paper-cut hills with soft drop shadows between layers, scrolling in parallax under a paper sun. |
| column_hall | showpiece | animated | no | 2 | An endless colonnade receding into warm fog, the camera dollying exactly one column spacing per loop, raymarched. |
| bayer_gradient | background | animated | no | 4 | A slow two-colour gradient rendered through an 8x8 Bayer matrix, the 1-bit dithered look, behind a hero or a docs header. |
| dither_wave | background | animated | no | 4 | A flowing noise field quantised to a four-colour palette with ordered dither, palette presets from handheld green to ink on paper, behind a landing page. |
| dither_landscape | showpiece | animated | no | 4 | Layered hills, a sun and drifting clouds in 1-bit noise dither, a looping retro adventure-game scene. |
| dither_orb | showpiece | animated | yes | 4 | A lit sphere shaded only in dithered black and white; the pointer moves the light around it. |
| halftone_cmyk | pattern | animated | no | 4 | Four rotated cyan, magenta, yellow and black dot screens over a drifting gradient, a misregistration slider, for a print-themed section or poster. |
| dither_loader | ui | animated | no | 4 | A progress bar that fills with a dissolving dither front, for a loading or upload state. |
| mesh_gradient | background | animated | no | 4 | Four to six colour points drifting and blending smoothly with optional grain, behind a product hero or sign-up card. |
| grain_gradient | background | animated | no | 4 | Soft gradient shapes under heavy tactile film grain, behind a portfolio header or an editorial page. |
| liquid_chrome | showpiece | animated | yes | 4 | A liquid-metal blob with banded reflections; the pointer pushes and dents its surface. |
| fluted_glass | texture | animated | no | 4 | Reeded glass refracting a colourful field drifting behind vertical flutes, flute width and refraction sliders, for a card or panel surface. |
| god_rays | background | animated | no | 4 | Light shafts from an off-screen source cutting through slow drifting dust, behind a launch page or a quiet hero. |
| ascii_field | pattern | animated | yes | 4 | A noise field drawn as ASCII characters from a tiny built-in bitmap font; the pointer stirs the field around it. |
| smoke_ring | showpiece | animated | no | 4 | A soft turbulent ring of smoke turning in place, lit from within against a dark ground. |
